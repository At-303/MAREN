import 'package:flutter/material.dart';
import 'package:maren_apps/screens/LoginScreen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://wbvykrqentuaepbdjaid.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndidnlrcnFlbnR1YWVwYmRqYWlkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE2MTE1NDIsImV4cCI6MjA4NzE4NzU0Mn0.pzgs5tCcb26kUjhBxCJud5ks9wT_3JvtsWe04gYwDuY',
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Maren',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: LoginScreen(),
    );
  }
}
