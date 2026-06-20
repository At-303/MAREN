import 'package:flutter/material.dart';

void showSnckBar(BuildContext context, String message){
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message),));
}