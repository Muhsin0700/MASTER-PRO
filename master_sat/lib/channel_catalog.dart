import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class SatChannel {
 const SatChannel(this.name,this.sat,this.pos,this.freq,this.pol,this.sr,this.fec,this.quality,this.access,this.source,this.date,[this.bissKey='']);
 final String name,sat,pos,freq,pol,sr,fec,quality,access,source,date,bissKey;
 String get tp => '$freq $pol • $sr • $fec';
 String get line => '$name — $sat $pos | $tp | DVB-S2/8PSK | $quality | $access${access=='BISS'?' | BISS: ${bissKey.isEmpty?'ключ не добавлен':bissKey}':''}';
}

// Стартовые записи каталога. Для новых каналов на 52.5°E частоты не указаны до проверки на ресивере.
const satChannels=<SatChannel>[
 SatChannel('Тоҷикистон','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('TV Safina','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('TV Bahoriston','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('Jahonnamo','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('Varzish TV','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','BISS','Satellite listings + current community report','23.12.2026','03 A0 1B BE 20 C1 6D 4E'),
 SatChannel('Sinamo TV','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('Футбол','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','BISS','Satellite listings + current community report','23.12.2026','12 34 00 46 AB CD 00 78'),
 SatChannel('TV Khatlon','Al Yah 1','52.5°E','11785','H','27500','3/4','SD','FTA','LyngSat','26.08.2026'),
 SatChannel('TV Badakhshon','Al Yah 1','52.5°E','11785','H','27500','3/4','SD','FTA','LyngSat','26.08.2026'),
 SatChannel('Sugd HD','Al Yah 1','52.5°E','11785','H','27500','3/4','HD','FTA','LyngSat','26.08.2026'),
 SatChannel('TV Kulob','Al Yah 1','52.5°E','—','—','—','—','Уточняется','Уточняется','Ожидает проверки на ресивере','23.12.2026'),
 SatChannel('TV Sayohi','Al Yah 1','52.5°E','—','—','—','—','Уточняется','Уточняется','Ожидает проверки на ресивере','23.12.2026'),
 SatChannel('Ilm Va Tabiat','Al Yah 1','52.5°E','—','—','—','—','Уточняется','Уточняется','Ожидает проверки на ресивере','23.12.2026'),
 SatChannel('TMT Shahnavoz','Al Yah 1','52.5°E','—','—','—','—','Уточняется','Уточняется','Ожидает проверки на ресивере','23.12.2026'),
 SatChannel('TV Dushanbe','NSS 12','57.0°E','11566','H','10750','3/4','Full HD','BISS','Официальный сайт ТВ Душанбе','22.12.2026'),
];;

class ChannelCatalogPage extends StatefulWidget {
 const ChannelCatalogPage({super.key});
 @override State<ChannelCatalogPage> createState()=>_ChannelCatalogPageState();
}
class _ChannelCatalogPageState extends State<ChannelCatalogPage>{
 final search=TextEditingController();
 String sat='Все спутники';
 bool fta=false,starOnly=false;
 final stars=<String>{},picked=<String>{};
 @override void dispose(){search.dispose();super.dispose();}
 Future<void> share(List<SatChannel> list) async {
  if(list.isEmpty)return;
  final text=StringBuffer('MASTER SAT — список каналов\nКаналов: ${list.length}\n\n');
  for(final c in list){text.writeln(c.line);}
  text.write('\nПараметры могут меняться. Перед настройкой проверьте актуальность.');
  await Share.share(text.toString(),subject:'Список каналов MASTER SAT');
 }
 @override Widget build(BuildContext context){
  final query=search.text.toLowerCase().trim();
  final list=satChannels.where((c)=>(sat=='Все спутники'||c.sat==sat)&&(!fta||c.access=='FTA')&&(!starOnly||stars.contains(c.name+c.pos))&&(query.isEmpty||('${c.name} ${c.sat} ${c.pos} ${c.freq}').toLowerCase().contains(query))).toList();
  final groups=<String,List<SatChannel>>{};
  for(final c in list){groups.putIfAbsent('${c.sat} • ${c.pos} / ${c.tp}',()=>[]).add(c);}
  final satOptions=['Все спутники','Türksat 42°E','Express 80°E',...{for(final c in satChannels)c.sat}];
  return Scaffold(appBar:AppBar(title:const Text('Каналы и частоты', style: TextStyle(color: Color(0xFFFFB547), fontWeight: FontWeight.bold)),actions:[
   IconButton(tooltip:'Поделиться списком',onPressed:()=>share(list),icon:const Icon(Icons.share)),
   IconButton(tooltip:'Избранное',onPressed:()=>setState(()=>starOnly=!starOnly),icon:Icon(starOnly?Icons.star:Icons.star_border)),
  ]),body:ListView(padding:const EdgeInsets.all(14),children:[
   TextField(controller:search,onChanged:(_)=>setState((){}),decoration:InputDecoration(hintText:'Поиск: футбол, новости, название или частота',prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(onPressed:(){search.clear();setState((){});},icon:const Icon(Icons.clear)),filled:true,fillColor:Colors.white,border:const OutlineInputBorder())),
   const SizedBox(height:10),
   DropdownButtonFormField<String>(value:sat,decoration:const InputDecoration(labelText:'Спутник',filled:true,border:OutlineInputBorder()),items:satOptions.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>sat=v??sat)),
   SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Только открытые каналы (FTA)'),value:fta,onChanged:(v)=>setState(()=>fta=v)),
   if(sat=='Türksat 42°E'||sat=='Express 80°E') Card(child:ListTile(leading:const Icon(Icons.info_outline),title:Text('$sat — список ожидает проверки'),subtitle:const Text('Пришли фото транспондеров и каналов с ресивера. Добавим только подтверждённые частоты и каналы.'))),
   const Card(child:ListTile(leading:Icon(Icons.update),title:Text('Дата данных источника'),subtitle:Text('В записях каталога: Al Yah 1 — исходные данные 26.08.2026; новые названия 23.12.2026 (частоты уточняются); NSS 12 — 22.12.2026. Это даты записей, не гарантия актуальности. Онлайн-обновление ещё не подключено.'))),
   Row(children:[Expanded(child:Text('Найдено: ${list.length}',style:const TextStyle(fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>picked.addAll(list.map((c)=>c.name+c.pos))),child:const Text('Выбрать все'))]),
   if(groups.isEmpty) const Padding(padding:EdgeInsets.all(24),child:Text('Каналы не найдены.',textAlign:TextAlign.center)),
   ...groups.entries.map((e)=>Card(child:ExpansionTile(initiallyExpanded:true,title:Text(e.key,style:const TextStyle(fontSize:13,fontWeight:FontWeight.bold)),subtitle:Text('Каналов: ${e.value.length}'),trailing:IconButton(icon:const Icon(Icons.share),onPressed:()=>share(e.value)),children:e.value.map((c){
    final id=c.name+c.pos; return CheckboxListTile(value:picked.contains(id),onChanged:(v)=>setState(()=>v==true?picked.add(id):picked.remove(id)),title:Text(c.name,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text('${c.quality} • ${c.access} • ${c.source} • ${c.date}'),if(c.access=='BISS')Text('BISS ключ: ${c.bissKey.isEmpty?'ожидает добавления':c.bissKey}',style:TextStyle(fontWeight:FontWeight.bold,color:c.bissKey.isEmpty?Colors.orange:Colors.greenAccent))]),secondary:IconButton(icon:Icon(stars.contains(id)?Icons.star:Icons.star_border,color:stars.contains(id)?Colors.amber:null),onPressed:()=>setState(()=>stars.contains(id)?stars.remove(id):stars.add(id))),controlAffinity:ListTileControlAffinity.leading);
   }).toList()))),
   const SizedBox(height:10),
   FilledButton.icon(onPressed:picked.isEmpty?null:()=>share(satChannels.where((c)=>picked.contains(c.name+c.pos)).toList()),icon:const Icon(Icons.send),label:Text('Отправить клиенту (${picked.length})')),
   const SizedBox(height:10),
   const Text('Важно: каталог пока не является полной или автоматически обновляемой базой. Записи Al Yah 1 и NSS 12 предварительные и требуют проверки на ресивере. Для TV Kulob, TV Sayohi, Ilm Va Tabiat и TMT Shahnavoz частоты уточняются. Для Türksat 42°E и Express 80°E частоты добавим после получения фотографий с ресивера. Параметры каналов могут изменяться.',style:TextStyle(fontSize:12,color:Colors.black54)),
  ]));
 }
}
