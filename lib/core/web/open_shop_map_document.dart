import 'dart:convert';

/// Isolated, keyless public map. Shop names are text, never executable HTML.
String openShopMapDocument(
  List<Map<String, Object?>> points,
  String token, {
  String? selected,
  bool picking = false,
}) {
  final payload =
      jsonEncode({
            'points': points,
            'token': token,
            'selected': selected,
            'picking': picking,
          })
          .replaceAll('<', r'\u003c')
          .replaceAll('>', r'\u003e')
          .replaceAll('&', r'\u0026');
  return '''<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<link rel="stylesheet" href="https://unpkg.com/maplibre-gl@6.21.0/dist/maplibre-gl.css">
<style>html,body,#map{height:100%;width:100%;margin:0}body{font:13px system-ui;background:#eef1ed}.store-pin{width:23px;height:23px;border:2px solid white;border-radius:50%;background:#e66b20;box-shadow:0 1px 5px #555;cursor:pointer}.maplibregl-ctrl-attrib{font:10px system-ui}</style>
</head><body><div id="map" aria-label="PetNest 公開店家地圖"></div>
<script type="module">
const initial=$payload, token=initial.token;
function send(event,id){parent.postMessage(JSON.stringify({token,event,id}),'*');}
try {
const maplibregl=await import('https://unpkg.com/maplibre-gl@6.21.0/dist/maplibre-gl.mjs');
const map=new maplibregl.Map({container:'map',style:'https://tiles.openfreemap.org/styles/liberty',
 center:[120.95,23.8],zoom:7,localIdeographFontFamily:'sans-serif'});
map.addControl(new maplibregl.NavigationControl({showCompass:false}),'top-left');
let signature='', selected=null, markers=[];
let pickedMarker;
function choose(lngLat,notify=true){
 const point=lngLat.wrap ? lngLat.wrap() : lngLat;
 if(!pickedMarker){
  pickedMarker=new maplibregl.Marker({color:'#4f609c',draggable:true}).setLngLat(point).addTo(map);
  pickedMarker.on('dragend',()=>choose(pickedMarker.getLngLat()));
 } else pickedMarker.setLngLat(point);
 if(notify)send('pick',{latitude:point.lat,longitude:point.lng});
}
if(initial.picking){
 map.getCanvas().style.cursor='crosshair';
 map.on('click',e=>choose(e.lngLat));
}
function render(data){
 const next=JSON.stringify(data.points), changed=next!==signature;
 const hadPicker=!!pickedMarker;
 if(changed){
  signature=next;markers.forEach(m=>m.remove());markers=[];
  const bounds=new maplibregl.LngLatBounds();
  if(initial.picking){
   if(data.points.length)choose({lng:data.points[0].lng,lat:data.points[0].lat},false);
  } else data.points.forEach(p=>{
   const element=document.createElement('button');element.className='store-pin';
   element.title=p.name;element.setAttribute('aria-label',p.name);
   element.addEventListener('click',()=>send('select',p.id));
   markers.push(new maplibregl.Marker({element}).setLngLat([p.lng,p.lat]).addTo(map));
   bounds.extend([p.lng,p.lat]);
  });
  if(data.points.length===1&&(!initial.picking||!hadPicker))map.jumpTo({center:[data.points[0].lng,data.points[0].lat],zoom:14});
  else if(data.points.length>1)map.fitBounds(bounds,{padding:24,maxZoom:15,animate:false});
 }
 if(data.selected!==selected){selected=data.selected;const p=data.points.find(p=>p.id===selected);if(p)map.jumpTo({center:[p.lng,p.lat],zoom:15});}
}
window.addEventListener('message',e=>{
 if(e.source!==parent||typeof e.data!=='string')return;
 try{const d=JSON.parse(e.data);if(d.token===token&&Array.isArray(d.points))render(d);}catch(_){}
});
map.on('error',()=>send('tile-error'));
map.on('webglcontextlost',()=>send('fatal'));
let readySent=false;
function sendReady(){if(!readySent){readySent=true;send('ready');}}
map.on('load',()=>{render(initial);map.resize();sendReady();});
window.addEventListener('pagehide',()=>map.remove());
} catch(_) {send('fatal');document.getElementById('map').textContent='地圖暫時無法載入，請重試。';}
</script></body></html>''';
}
