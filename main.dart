import 'dart:math' as math;
import 'package:flutter/material.dart';

void main()=>runApp(const App());

class App extends StatelessWidget{
  const App({super.key});
  @override Widget build(BuildContext c)=>MaterialApp(
    debugShowCheckedModeBanner:false,
    title:'Laxmi Traders Irrigation Pro',
    theme:ThemeData(useMaterial3:true,colorSchemeSeed:Colors.green),
    home:const DesignPage());
}

class DesignPage extends StatefulWidget{
  const DesignPage({super.key});
  @override State<DesignPage> createState()=>_DesignPageState();
}

class _DesignPageState extends State<DesignPage>{
  final farmW=TextEditingController(text:'40');
  final lateralL=TextEditingController(text:'140');
  final bed=TextEditingController(text:'1.2');
  final emitSpace=TextEditingController(text:'0.30');
  final emitLph=TextEditingController(text:'2');
  final sectors=TextEditingController(text:'4');
  final mainL=TextEditingController(text:'70');
  final subL=TextEditingController(text:'40');
  final mainFlow=TextEditingController(text:'35');
  final elevation=TextEditingController(text:'5');
  final outletPressure=TextEditingController(text:'10');
  final pumpHead=TextEditingController(text:'35');

  String diameter='75';
  String lateralDiameter='16';
  Map<String,String> result={};
  List<String> recommendations=[];

  double n(TextEditingController c)=>double.tryParse(c.text.trim())??0;

  double friction(double L,double q,double d,{double C=140}){
    if(L<=0||q<=0||d<=0)return 0;
    return 10.67*L*math.pow(q,1.852)/(math.pow(C,1.852)*math.pow(d,4.87));
  }

  double lateralLoss(double L,double q,double d){
    // Approximate full-flow loss; empirical reduction factor for distributed outlets.
    return friction(L,q,d,C:140)*0.36;
  }

  String recommendPipe(double q,double L){
    const sizes=[40.0,50.0,63.0,75.0,90.0,110.0,125.0,160.0];
    for(final mm in sizes){
      final h=friction(L,q,mm/1000);
      if(h<=4.0)return mm.toInt().toString();
    }
    return sizes.last.toInt().toString();
  }

  void calculate(){
    final beds=n(farmW)>0&&n(bed)>0?(n(farmW)/n(bed)).floor():0;
    final emitPer=n(emitSpace)>0?(n(lateralL)/n(emitSpace)).ceil():0;
    final totalEmit=beds*emitPer;
    final totalFlow=totalEmit*n(emitLph)/1000;
    final sectorCount=math.max(1,n(sectors)).toInt();
    final sectorFlow=totalFlow/sectorCount;

    final q=sectorFlow/3600;
    final mainLoss=friction(n(mainL),q,n(diameter)/1000);
    final subLoss=friction(n(subL),q,n(diameter)/1000);
    final latLoss=lateralLoss(n(lateralL),(emitPer*n(emitLph))/3600,n(lateralDiameter)/1000);
    final totalHead=mainLoss+subLoss+latLoss+n(elevation)+n(outletPressure);
    final margin=n(pumpHead)-totalHead;
    final rec=recommendPipe(q,n(mainL));

    recommendations=[];
    if(mainLoss>4)recommendations.add('Main pipe friction loss is high; consider increasing diameter.');
    if(subLoss>4)recommendations.add('Sub-main friction loss is high; consider increasing diameter.');
    if(latLoss>3)recommendations.add('Lateral pressure loss is high; verify lateral length/diameter and pressure-compensating emitters.');
    if(margin<0)recommendations.add('Pump rated head is below estimated required head; verify pump curve or redesign sectors.');
    if(recommendations.isEmpty)recommendations.add('Preliminary hydraulic design is within the selected loss limits. Verify with field measurements.');

    setState(()=>result={
      'Beds / Laterals':'$beds',
      'Emitters / Lateral':'$emitPer',
      'Total Emitters':'$totalEmit',
      'Total System Flow':'${totalFlow.toStringAsFixed(3)} m³/hr',
      'Sector Flow':'${sectorFlow.toStringAsFixed(3)} m³/hr',
      'Main Pipe':'$diameter mm',
      'Recommended Main':'$rec mm',
      'Main Friction Loss':'${mainLoss.toStringAsFixed(2)} m',
      'Sub-main Friction Loss':'${subLoss.toStringAsFixed(2)} m',
      'Lateral Loss (approx.)':'${latLoss.toStringAsFixed(2)} m',
      'Estimated Total Head':'${totalHead.toStringAsFixed(2)} m',
      'Pump Head':'${n(pumpHead).toStringAsFixed(2)} m',
      'Head Margin':'${margin.toStringAsFixed(2)} m',
    });
  }

  Widget field(String label,TextEditingController c,{String? suffix})=>Padding(
    padding:const EdgeInsets.only(bottom:10),
    child:TextField(controller:c,keyboardType:const TextInputType.numberWithOptions(decimal:true),
      decoration:InputDecoration(labelText:label,suffixText:suffix,border:const OutlineInputBorder())));

  Widget sec(String title,IconData icon,List<Widget> children)=>Card(
    margin:const EdgeInsets.only(bottom:12),
    child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,
      children:[Row(children:[Icon(icon),const SizedBox(width:8),Text(title,
        style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))]),
      const SizedBox(height:12),...children])));

  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Laxmi Traders • Irrigation v1.2'),centerTitle:true),
    body:SingleChildScrollView(padding:const EdgeInsets.all(14),child:Column(children:[
      sec('1. Multi-Sector Drip Design',Icons.water_drop,[
        Row(children:[Expanded(child:field('Field Width',farmW,suffix:'m')),
          const SizedBox(width:8),Expanded(child:field('Bed Spacing',bed,suffix:'m'))]),
        field('Lateral Length',lateralL,suffix:'m'),
        Row(children:[Expanded(child:field('Emitter Spacing',emitSpace,suffix:'m')),
          const SizedBox(width:8),Expanded(child:field('Emitter Discharge',emitLph,suffix:'LPH'))]),
        field('Number of Sectors',sectors),
      ]),
      sec('2. Main / Sub-main',Icons.plumbing,[
        field('Main Length',mainL,suffix:'m'),
        field('Sub-main Length / Sector',subL,suffix:'m'),
        DropdownButtonFormField<String>(
          value:diameter,decoration:const InputDecoration(labelText:'Main Pipe Diameter',
          border:OutlineInputBorder()),items:['40','50','63','75','90','110','125','160']
          .map((x)=>DropdownMenuItem(value:x,child:Text('$x mm'))).toList(),
          onChanged:(x)=>setState(()=>diameter=x??diameter)),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(
          value:lateralDiameter,decoration:const InputDecoration(labelText:'Lateral Diameter',
          border:OutlineInputBorder()),items:['12','16','20']
          .map((x)=>DropdownMenuItem(value:x,child:Text('$x mm'))).toList(),
          onChanged:(x)=>setState(()=>lateralDiameter=x??lateralDiameter)),
      ]),
      sec('3. Pump & Head',Icons.settings,[
        field('Total Design Flow',mainFlow,suffix:'m³/hr'),
        field('Elevation Difference',elevation,suffix:'m'),
        field('Required Outlet Pressure Head',outletPressure,suffix:'m'),
        field('Pump Rated Head',pumpHead,suffix:'m'),
      ]),
      SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:calculate,
        icon:const Icon(Icons.calculate),label:const Padding(padding:EdgeInsets.all(14),
        child:Text('CALCULATE V1.2 DESIGN')))),
      if(result.isNotEmpty)sec('Hydraulic Result',Icons.analytics,result.entries.map((e)=>Padding(
        padding:const EdgeInsets.symmetric(vertical:5),
        child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Flexible(child:Text(e.key)),const SizedBox(width:8),
          Flexible(child:Text(e.value,textAlign:TextAlign.right,style:const TextStyle(fontWeight:FontWeight.bold)))
        ]))).toList()),
      if(recommendations.isNotEmpty)sec('Design Recommendations',Icons.lightbulb,
        recommendations.map((x)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),
          child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            const Icon(Icons.check_circle_outline,size:19),const SizedBox(width:7),Expanded(child:Text(x))
          ]))).toList()),
      const Card(child:Padding(padding:EdgeInsets.all(12),child:Text(
        'Important: v1.2 is a preliminary hydraulic design aid. The distributed-outlet lateral model uses an approximate reduction factor. Final installation must verify actual internal diameter, pipe material/C value, emitter pressure-flow curve, elevation, filtration, fittings, sector flow and pump curve.',
        style:TextStyle(fontSize:12))))
    ])));
}
