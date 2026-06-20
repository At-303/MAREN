import 'package:flutter/material.dart';

class AppColors {
  // الألوان الرئيسية للتطبيق
  static const primary = Color(0xFFA8D5E5);   // الأزرق المتوسط (للأزرار والتبويبات المختارة)
  static const secondary = Color(0xFFCDE8F2);  // الأزرق الفاتح (للهيدر والتقويم من الأعلى)
  static const background = Color(0xFFE3F4F9); // لون الخلفية الفاتح جداً (للتظليل)
  static const greyBg = Color(0xFFE3E1E1);   // لون الرمادي الفاتح (للتبويبات غير المختارة)
  
  // ألوان النصوص
  static const textBlack = Colors.black87;
  static const textGrey = Color(0xFF6C6B6B);
  static const white = Colors.white;

  AppColors(brightness);
}

class AppTextStyles {
  
  static const h1 = TextStyle(
    fontSize: 22, 
    fontWeight: FontWeight.bold, 
    color: AppColors.textBlack,
    letterSpacing: 1.1,
  );

  static const h2 = TextStyle(
    fontSize: 16, 
    fontWeight: FontWeight.bold, 
    color: AppColors.textBlack,
  );

  static const body = TextStyle(
    fontSize: 13, 
    color: AppColors.textBlack,
  );

  static const caption = TextStyle(
    fontSize: 11, 
    color: AppColors.textBlack,
  );
}