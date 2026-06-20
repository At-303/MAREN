import 'package:supabase_flutter/supabase_flutter.dart';
//import 'package:flutter/material.dart';

class AuthService {
  final suabase = Supabase.instance.client;

  //signup function
  Future<String?> signup(String email, String password) async {
    try {
      final response = await suabase.auth.signUp(
        password: password,
        email: email,
      );

      if (response.user != null) {
        return null; //indicate singup sucess
      }
      return "An unknow error occurred";
    } on AuthApiException catch (e) {
      return e.message;
    } catch (e) {
      return "Error: $e";
    }
  }

  //login function
  Future<String?> login(String email, String password) async {
    try {
      final response = await suabase.auth.signInWithPassword(
        password: password,
        email: email,
      );

      if (response.user != null) {
        return null; //indicate singup sucess
      }
      return "Invalid email or password";
    } on AuthApiException catch (e) {
      return e.message;
    } catch (e) {
      return "Error: $e";
    }
  }
}
