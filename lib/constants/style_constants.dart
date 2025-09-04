import 'package:flutter/material.dart'; 

class AppColors {
  static const Color primary = Color(0xFF00BFA5); // Teal
  static const Color secondary = Color(0xFF2962FF); // Blue
  static const Color offline = Color(0xFF9E9E9E); // Grey
}

class TextStyles {
  static const TextStyle heading = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );
  
  static const TextStyle body = TextStyle(
    fontSize: 16,
    color: Colors.black87,
  );
}