import 'package:flutter/material.dart';

class SegmentBar extends StatelessWidget{
final int CurrentIndex;

final Function(int) onChanged;

final Color color;

const SegmentBar({
  super.key,
  required this.CurrentIndex,
  required this.onChanged,
  required this.color,
});

@override 
Widget build (BuildContext context){
  return Container(
    height: 42,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(24),

    ),
    child: Row(
      children: [
        segment("Case details",0),
        segment("Report",1),
        segment("Appointments",2),

      ],
      ),
  );
}

Widget segment(String text, int index){
  final selected = CurrentIndex == index;

  return Expanded(
    child: GestureDetector(
      onTap: () => onChanged(index),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color: Colors.transparent, //لون تابوكس الصغار 
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
         text,
         style: TextStyle(
          fontWeight: FontWeight.w600,
          color:selected ? Colors.black: Colors.grey.shade700,
         ),
        ),
      ),
    )
  );
}
}