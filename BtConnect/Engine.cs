using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Runtime.InteropServices.WindowsRuntime;
using Windows.Foundation;
using Windows.Devices.Bluetooth;
using Windows.Devices.Bluetooth.Advertisement;
using Windows.Devices.Bluetooth.GenericAttributeProfile;
using Windows.Devices.Enumeration;
using Windows.Networking.Sockets;
using Windows.Storage.Streams;

public class Dev { public string Mac="", Name="", Id="", Kind=""; public int Rssi; public string Battery="", Advert="", Reply=""; public ConcurrentQueue<int> History=new ConcurrentQueue<int>(); public bool Paired, Connected; public DateTime Seen; }
public class Chan { public string Label; public GattCharacteristic C; public override string ToString(){ return Label; } }

public class Bt {
  public ConcurrentDictionary<string,Dev> Devices = new ConcurrentDictionary<string,Dev>();
  public ConcurrentQueue<string> Log = new ConcurrentQueue<string>();
  public ConcurrentQueue<Chan> Found = new ConcurrentQueue<Chan>();
  BluetoothLEAdvertisementWatcher adv; DeviceWatcher watch;
  Dictionary<string,string> ids = new Dictionary<string,string>();
  BluetoothLEDevice le; List<GattDeviceService> services = new List<GattDeviceService>();
  HashSet<GattCharacteristic> subs = new HashSet<GattCharacteristic>();
  StreamSocket sock; DataWriter tx;

  // own waiting and buffer helpers: System.Runtime.WindowsRuntime cannot be compiled against on a normal PC
  public bool Guide=true; ulong leAddr;
  void Why(string t){ if(Guide) Say("   > "+t); }
  static Dictionary<string,string> known="1800=Generic Access;1801=Generic Attribute;180a=Device Information;180d=Heart Rate;180f=Battery Service;1812=Human Interface Device;1101=Serial Port;110a=Audio Source;110b=Audio Sink;110c=Remote Control Target;110e=Remote Control;111e=Hands-Free;1108=Headset;1105=Object Push;1124=Classic HID;2a00=Device Name;2a01=Appearance;2a05=Service Changed;2a19=Battery Level;2a24=Model Number;2a25=Serial Number;2a26=Firmware Revision;2a27=Hardware Revision;2a28=Software Revision;2a29=Manufacturer Name;2a37=Heart Rate Measurement;2a4a=HID Information;2a4b=Report Map;2a4d=Report;2a50=PnP ID".Split(';').Select(x=>x.Split('=')).ToDictionary(x=>x[0],x=>x[1]);
  static string Short(Guid g){ var t=g.ToString(); return t.StartsWith("0000")&&t.EndsWith("-0000-1000-8000-00805f9b34fb")?t.Substring(4,4):t; }
  public static string Plain(Guid g){ var k=Short(g); string n; return known.TryGetValue(k,out n)?n+" ("+k+")":k.Length==4?"Standard "+k:"Maker-specific "+k; }
  static string Value(Guid g, byte[] b){ var k=Short(g); if(k=="2a19"&&b.Length>0) return b[0]+"%";
    if(k=="2a00"||(k.CompareTo("2a24")>=0&&k.CompareTo("2a29")<=0&&k.Length==4)) return Encoding.UTF8.GetString(b); return Show(b); }
  void Advert(Dev d, BluetoothLEAdvertisementReceivedEventArgs e){
    var t=new StringBuilder(); var a=e.Advertisement;
    t.AppendLine(e.AdvertisementType+"  "+e.RawSignalStrengthInDBm+" dBm  at "+DateTime.Now.ToString("HH:mm:ss"));
    if(a.LocalName!="") t.AppendLine("Name: "+a.LocalName);
    foreach(var u in a.ServiceUuids) t.AppendLine("Offers service: "+Plain(u));
    foreach(var m in a.ManufacturerData) t.AppendLine("Maker data, company 0x"+m.CompanyId.ToString("X4")+": "+Show(Bytes(m.Data)));
    foreach(var x in a.DataSections) t.AppendLine("Raw section 0x"+x.DataType.ToString("X2")+": "+Show(Bytes(x.Data)));
    if(e.AdvertisementType==BluetoothLEAdvertisementType.ScanResponse) d.Reply=t.ToString(); else d.Advert=t.ToString();
    d.History.Enqueue(e.RawSignalStrengthInDBm); int old; while(d.History.Count>120) d.History.TryDequeue(out old);
  }
  // the minor class number means different things for each major class, so the enum name alone is misleading
  static string Minor(BluetoothClassOfDevice c){ int n=(int)c.MinorClass;
    if(c.MajorClass!=BluetoothMajorClass.Peripheral) return c.MajorClass==BluetoothMajorClass.AudioVideo||n==0?c.MinorClass.ToString():"subtype "+n;
    var kind=new[]{"","Joystick","Gamepad","Remote control","Sensor","Digitizer tablet","Card reader"}; var input=new[]{"","Keyboard","Pointing device","Keyboard and pointer"};
    var t=((n&15)<kind.Length?kind[n&15]:"")+" "+input[(n>>4)&3]; return t.Trim()==""?"unspecified":t.Trim(); }
  void ReadInfo(Dev d, IEnumerable<GattDeviceService> list){
    foreach(var s in list){ var k=Short(s.Uuid); if(k!="180a"&&k!="180f") continue;
      var r=Wait(s.GetCharacteristicsAsync(BluetoothCacheMode.Uncached)); if(r.Status!=GattCommunicationStatus.Success) continue;
      foreach(var c in r.Characteristics){ if(!c.CharacteristicProperties.HasFlag(GattCharacteristicProperties.Read)) continue;
        var v=Wait(c.ReadValueAsync(BluetoothCacheMode.Uncached)); if(v.Status!=GattCommunicationStatus.Success) continue;
        var text=Value(c.Uuid,Bytes(v.Value)); Say("  "+Plain(c.Uuid)+": "+text); if(Short(c.Uuid)=="2a19") d.Battery=text; } }
  }
  public void Details(string mac){ Run("Details",()=>{
    var d=Get(mac); Say("--- Details for "+mac+" "+d.Name+" ("+d.Kind+", "+(d.Paired?"paired":"not paired")+")");
    if(d.Kind.Contains("Classic")){ var c=Wait(BluetoothDevice.FromBluetoothAddressAsync(Addr(mac)));
      if(c!=null){ Say("  Device type: "+c.ClassOfDevice.MajorClass+" / "+Minor(c.ClassOfDevice)+"; "+c.ConnectionStatus);
        var rf=Wait(c.GetRfcommServicesAsync(BluetoothCacheMode.Cached)).Services;
        foreach(var v in rf) Say("  Serial-style service: "+Plain(v.ServiceId.Uuid));
        if(rf.Count==0) Say("  No serial-style (RFCOMM) services listed. Controllers, mice and keyboards use HID, which is not listed here.");
        Say("  Battery: "+(d.Battery==""?"not reported to this app":d.Battery)); } }
    if(d.Kind.Contains("BLE")){
      if(le!=null&&leAddr==Addr(mac)) ReadInfo(d,services.ToArray());
      else using(var l=Wait(BluetoothLEDevice.FromBluetoothAddressAsync(Addr(mac)))){ if(l!=null){
        Say("  Appearance category: "+l.Appearance.Category+"; "+l.ConnectionStatus);
        var r=Wait(l.GetGattServicesAsync(BluetoothCacheMode.Uncached)); Say("  BLE services: "+r.Status);
        foreach(var v in r.Services) Say("  BLE service: "+Plain(v.Uuid));
        try{ ReadInfo(d,r.Services); } finally{ foreach(var v in r.Services) v.Dispose(); } } } }
    Why("A service is a function the device offers. Maker and model appear only if the device reports them."); });
  }
  static void Finish(IAsyncInfo op){ while(op.Status==AsyncStatus.Started) System.Threading.Thread.Sleep(10);
    if(op.Status==AsyncStatus.Error) throw op.ErrorCode; if(op.Status==AsyncStatus.Canceled) throw new Exception("cancelled"); }
  static T Wait<T>(IAsyncOperation<T> op){ Finish(op); return op.GetResults(); }
  static IBuffer Buf(byte[] b){ var w=new DataWriter(); w.WriteBytes(b); return w.DetachBuffer(); }
  static byte[] Bytes(IBuffer b){ var a=new byte[b.Length]; if(a.Length>0) DataReader.FromBuffer(b).ReadBytes(a); return a; }
  static string Mac(ulong a){ return string.Join(":", BitConverter.GetBytes(a).Take(6).Reverse().Select(b=>b.ToString("X2"))); }
  static ulong Addr(string m){ return Convert.ToUInt64(m.Replace(":",""),16); }
  static string Show(byte[] b){ return BitConverter.ToString(b).Replace("-"," ")+"  | "+new string(b.Select(x=>x>31&&x<127?(char)x:'.').ToArray()); }
  void Say(string s){ Log.Enqueue(DateTime.Now.ToString("HH:mm:ss.fff")+"  "+s); }
  void Run(string what, Action a){ Task.Run(()=>{ try{ a(); }catch(Exception e){ Say(what+" failed: "+e.GetBaseException().Message); } }); }
  Dev Get(string mac){ return Devices.GetOrAdd(mac, m=>new Dev{Mac=m}); }

  public void Scan(){
    Stop(); Devices.Clear();
    adv = new BluetoothLEAdvertisementWatcher(); adv.ScanningMode = BluetoothLEScanningMode.Active;
    adv.Received += (s,e)=>{ var d=Get(Mac(e.BluetoothAddress)); Advert(d,e); d.Rssi=e.RawSignalStrengthInDBm; d.Seen=DateTime.Now;
      if(e.Advertisement.LocalName!="") d.Name=e.Advertisement.LocalName; if(!d.Kind.Contains("BLE")) d.Kind=(d.Kind+" BLE").Trim(); };
    string q="System.Devices.Aep.ProtocolId:=\"{e0cbf06c-cd8b-4647-bb8a-263b43f0f974}\" OR System.Devices.Aep.ProtocolId:=\"{bb7bb05e-5972-42b5-94fc-76eaa7084d49}\"";
    watch = DeviceInformation.CreateWatcher(q, new[]{"System.Devices.Aep.DeviceAddress","System.Devices.Aep.IsConnected","System.Devices.Aep.ProtocolId"}, DeviceInformationKind.AssociationEndpoint);
    watch.Added += (s,i)=>{ object a; if(!i.Properties.TryGetValue("System.Devices.Aep.DeviceAddress",out a)||a==null) return;
      var d=Get(a.ToString().ToUpper()); lock(ids) ids[i.Id]=d.Mac;
      if(i.Name!="") d.Name=i.Name; d.Id=i.Id; d.Paired=i.Pairing.IsPaired; d.Seen=DateTime.Now;
      var kind=i.Id.StartsWith("BluetoothLE")?"BLE":"Classic"; if(!d.Kind.Contains(kind)) d.Kind=(d.Kind+" "+kind).Trim();
      object c; if(i.Properties.TryGetValue("System.Devices.Aep.IsConnected",out c)&&c!=null) d.Connected=(bool)c; };
    watch.Updated += (s,u)=>{ string m; lock(ids){ if(!ids.TryGetValue(u.Id,out m)) return; }
      object c; if(u.Properties.TryGetValue("System.Devices.Aep.IsConnected",out c)&&c!=null) Get(m).Connected=(bool)c; };
    watch.Removed += (s,u)=>{};
    adv.Start(); watch.Start(); Say("Scanning"); Why("Discovery: BLE devices broadcast short adverts, and Windows also asks who is nearby. Signal nearer 0 dBm is stronger.");
  }
  public void Stop(){ if(adv!=null){ adv.Stop(); adv=null; } if(watch!=null){ try{watch.Stop();}catch{} watch=null; } }

  public void Pair(string mac, string pin, bool unpair){ Run("Pairing",()=>{
    var d=Get(mac); DeviceInformation info;
    if(d.Id!="") info=Wait(DeviceInformation.CreateFromIdAsync(d.Id));
    else info=Wait(BluetoothLEDevice.FromBluetoothAddressAsync(Addr(mac))).DeviceInformation;
    if(unpair){ Say("Unpair: "+Wait(info.Pairing.UnpairAsync()).Status); d.Paired=false; return; }
    Why("Pairing: both sides agree security keys and remember each other. A PIN is used only if asked for.");
    var c=info.Pairing.Custom;
    TypedEventHandler<DeviceInformationCustomPairing,DevicePairingRequestedEventArgs> h=(s,e)=>{
      if(e.PairingKind==DevicePairingKinds.ProvidePin) e.Accept(pin);
      else { if(e.PairingKind==DevicePairingKinds.ConfirmPinMatch) Say("Confirming PIN "+e.Pin); e.Accept(); } };
    c.PairingRequested+=h;
    var r=Wait(c.PairAsync(DevicePairingKinds.ConfirmOnly|DevicePairingKinds.ProvidePin|DevicePairingKinds.ConfirmPinMatch));
    c.PairingRequested-=h; Say("Pair: "+r.Status); d.Paired=r.Status==DevicePairingResultStatus.Paired||r.Status==DevicePairingResultStatus.AlreadyPaired; });
  }

  public void ConnectLe(string mac){ Disconnect(); Run("BLE connect",()=>{
    Why("Connecting over Low Energy, then asking for services and the values (characteristics) inside each."); leAddr=Addr(mac);
    le=Wait(BluetoothLEDevice.FromBluetoothAddressAsync(leAddr));
    if(le==null) throw new Exception("device not found; scan again and keep it awake");
    var res=Wait(le.GetGattServicesAsync(BluetoothCacheMode.Uncached)); Say("GATT services: "+res.Status);
    foreach(var s in res.Services){ services.Add(s); Say("Service "+Plain(s.Uuid));
      var cr=Wait(s.GetCharacteristicsAsync(BluetoothCacheMode.Uncached));
      if(cr.Status!=GattCommunicationStatus.Success){ Say("  characteristics: "+cr.Status); continue; }
      foreach(var ch in cr.Characteristics){ var label=Plain(ch.Uuid)+"  ["+ch.CharacteristicProperties+"]"; Say("  "+label); Found.Enqueue(new Chan{Label=label,C=ch}); } } });
  }
  public void ConnectSerial(string mac){ Disconnect(); Run("Serial connect",()=>{
    Why("Serial: looking for a classic service that carries raw bytes both ways.");
    var dev=Wait(BluetoothDevice.FromBluetoothAddressAsync(Addr(mac)));
    var res=Wait(dev.GetRfcommServicesAsync(BluetoothCacheMode.Uncached));
    foreach(var s in res.Services) Say("RFCOMM service "+Plain(s.ServiceId.Uuid));
    var svc=res.Services.FirstOrDefault(s=>s.ServiceId.Uuid.ToString().StartsWith("00001101")) ?? res.Services.FirstOrDefault();
    if(svc==null) throw new Exception("no serial service ("+res.Error+")");
    var k=new StreamSocket();
    var conn=k.ConnectAsync(svc.ConnectionHostName, svc.ConnectionServiceName, SocketProtectionLevel.BluetoothEncryptionAllowNullAuthentication);
    Finish(conn); conn.GetResults();
    sock=k; tx=new DataWriter(k.OutputStream); var rx=new DataReader(k.InputStream); rx.InputStreamOptions=InputStreamOptions.Partial; Say("Serial connected");
    uint n;
    while((n=Wait(rx.LoadAsync(1024)))>0){ var got=new byte[n]; rx.ReadBytes(got); Say("RX "+Show(got)); }
    Say("Serial closed by device"); });
  }
  public void Send(Chan ch, byte[] data, bool noReply){ Run("Send",()=>{
    Why("Write: sending bytes to the device. Their meaning is defined by the service or the maker.");
    if(ch==null){ if(tx==null) throw new Exception("pick a characteristic, or connect serial"); tx.WriteBytes(data); Wait(tx.StoreAsync()); Say("TX "+Show(data)); }
    else { var o=noReply?GattWriteOption.WriteWithoutResponse:GattWriteOption.WriteWithResponse;
      Say("Write "+Show(data)+" -> "+Wait(ch.C.WriteValueAsync(Buf(data),o))); } });
  }
  public void Read(Chan ch){ Run("Read",()=>{ Why("Read: asking the device for the current value once."); var r=Wait(ch.C.ReadValueAsync(BluetoothCacheMode.Uncached));
    Say(r.Status==GattCommunicationStatus.Success?"Read "+Plain(ch.C.Uuid)+": "+Value(ch.C.Uuid,Bytes(r.Value)):"Read: "+r.Status); }); }
  void Changed(GattCharacteristic c, GattValueChangedEventArgs e){ Say("Notify "+Plain(c.Uuid)+"  "+Show(Bytes(e.CharacteristicValue))); }
  public void Subscribe(Chan ch){ Run("Subscribe",()=>{
    bool on=!subs.Contains(ch.C); Why("Subscribe: the device sends the value when it changes, so you need not keep reading.");
    var v=!on?GattClientCharacteristicConfigurationDescriptorValue.None
      : ch.C.CharacteristicProperties.HasFlag(GattCharacteristicProperties.Notify)?GattClientCharacteristicConfigurationDescriptorValue.Notify
      : GattClientCharacteristicConfigurationDescriptorValue.Indicate;
    if(on){ ch.C.ValueChanged+=Changed; subs.Add(ch.C); } else { ch.C.ValueChanged-=Changed; subs.Remove(ch.C); }
    Say((on?"Subscribe ":"Unsubscribe ")+Wait(ch.C.WriteClientCharacteristicConfigurationDescriptorAsync(v))); });
  }
  public void Disconnect(){
    if(le!=null||sock!=null) Why("Disconnect closes this app's link. Pairing is kept, and Windows may stay connected for its own use.");
    foreach(var c in subs) c.ValueChanged-=Changed; subs.Clear();
    foreach(var s in services) s.Dispose(); services.Clear();
    if(le!=null){ le.Dispose(); le=null; }
    if(sock!=null){ sock.Dispose(); sock=null; tx=null; }
    Chan x; while(Found.TryDequeue(out x)){}
  }
}
