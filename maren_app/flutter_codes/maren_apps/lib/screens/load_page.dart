// load_page 
import 'package:flutter/material.dart';
import 'package:maren_apps/tools/app_theme.dart';

class LoadPage extends StatefulWidget {
  const LoadPage({super.key});

  @override
  State<LoadPage> createState() => _LoadPageState();
}

class _LoadPageState extends State<LoadPage> {

 @override
  void initState() {
    super.initState();
    // navigation happens after the first frame
    WidgetsBinding.instance.addPostFrameCallback((__) {
      _startLoading();
    });
  }

  void _startLoading() async {
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      Navigator.pushReplacementNamed(context, "/report_pages");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold( 
      backgroundColor: AppColors.primary,    
      body: Center(     
        child: Column(             
          mainAxisAlignment: MainAxisAlignment.center,
          children:[                     
            SizedBox(height: 20),        
            Image.asset('images/maren.png', scale: 10,)
          ],
        ),
      ),
    );
  }
}
  
 