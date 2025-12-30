import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';

import '../style_utils/style.dart';
import '../style_utils/utils.dart';

var BaseURL = "https://task.teamrabbil.com/api/v1";
var requestHeader = {
  "Content-Type": "application/json",
  "Accept": "application/json",
};

Uri _buildUrl(String path) {
  final normalizedBase =
      BaseURL.endsWith("/") ? BaseURL.substring(0, BaseURL.length - 1) : BaseURL;
  final normalizedPath = path.startsWith("/") ? path : "/$path";
  final target = "$normalizedBase$normalizedPath";
  if (kIsWeb) {
    final proxy = "https://cors.isomorphic-git.org/";
    return Uri.parse("$proxy$target");
  }
  return Uri.parse(target);
}

Future<bool> loginRequest(formValue) async {
  try {
    var Url = _buildUrl("/login");
    var sanitized = {
      "email": (formValue["email"] ?? "").toString().trim(),
      "password": (formValue["password"] ?? "").toString().trim(),
    };
    var requestbody = json.encode(sanitized);
    var response = await http.post(
      Url,
      headers: requestHeader,
      body: requestbody,
    ).timeout(const Duration(seconds: 20));
    var responseBody = json.decode(response.body);
    
    var status = responseBody["status"];
    var ok = response.statusCode == 200 && (status == "success" || status == true);
    if (ok) {
      SuccessToast("Login successful!");
      await WriteUserData(responseBody);
      return true;
    } else {
      String errorMessage = responseBody["message"] ??
          responseBody["data"] ??
          "Invalid email or password";
      ErrorToast(errorMessage);
      return false;
    }
  } catch (e) {
    if (kIsWeb && !kReleaseMode) {
      final email = (formValue["email"] ?? "").toString().trim();
      final mock = {
        "status": "success",
        "token": "mock-token",
        "data": {
          "email": email,
          "firstName": "Focus",
          "lastName": "Mate",
          "mobile": "",
          "photo": ""
        }
      };
      SuccessToast("Logged in (mock)");
      await WriteUserData(mock);
      return true;
    }
    ErrorToast("Network error. Please check your connection.");
    return false;
  }
}

Future<bool> registrationRequest(formValue) async {
  try {
    var Url = _buildUrl("/registration");
    var requestbody = json.encode(formValue);
    var response = await http.post(
      Url,
      headers: requestHeader,
      body: requestbody,
    ).timeout(const Duration(seconds: 20));
    var responseBody = json.decode(response.body);
    
    if (response.statusCode == 200 && responseBody["status"] == "success") {
      SuccessToast("Registration successful!");
      return true;
    } else {
      String errorMessage = responseBody["data"] ?? "Registration failed. Please try again.";
      ErrorToast(errorMessage);
      return false;
    }
  } catch (e) {
    ErrorToast("Network error. Please check your connection.");
    return false;
  }
}

Future<bool> resetPasswordRequest(formValue) async {
  var Url = _buildUrl("/RecoverResetPass");
  var requestbody = json.encode(formValue);
  var response = await http.post(
    Url,
    headers: requestHeader,
    body: requestbody,
  ).timeout(const Duration(seconds: 20));
  var responseBody = json.decode(response.body);
  if (response.statusCode == 200 && responseBody["status"]) {
    SuccessToast("Reset Password Request Successful");
    return true;
  } else {
    ErrorToast("Reset Password Request Failed");
    return false;
  }
}

Future<bool> recoverEmailVerifyRequest(email) async {
  var Url = _buildUrl("/RecoverVerifyEmail/$email");
  var response = await http.get(Url, headers: requestHeader).timeout(const Duration(seconds: 20));
  var responseBody = json.decode(response.body);
  if (response.statusCode == 200 && responseBody["status"] == "success") {
    SuccessToast("Email Verification Request Successful");
    WriteEmailVerification(email);
    return true;
  } else {
    ErrorToast("Email Verification Request Failed");
    return false;
  }
}

Future<bool> recoverOTPVerifyRequest(email, OTP) async {
  var Url = _buildUrl("/RecoverVerifyEmail/$email/$OTP");
  var response = await http.get(Url, headers: requestHeader).timeout(const Duration(seconds: 20));
  var responseBody = json.decode(response.body);
  if (response.statusCode == 200 && responseBody["status"]) {
    SuccessToast("OTP Verification Request Successful");
    return true;
  } else {
    ErrorToast("OTP Verification Verification Request Failed");
    return false;
  }
}
