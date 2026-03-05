import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:rcourier_service/forgot_password/forgot_password_otp.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/login/login.dart';
import 'package:rcourier_service/otp/otp_screen.dart';

class ForgotPasswordController extends GetxController {
  TextEditingController email = TextEditingController();
  TextEditingController newpassword = TextEditingController();
  List<TextEditingController> otpControllers =
      List.generate(4, (index) => TextEditingController());
  List<FocusNode> focusNodes = List.generate(4, (index) => FocusNode());
  Future sendEmail({
    required String name,
    required String email,
    required String subject,
    //required String message,
  }) async {
    final serviceId = 'service_7dzn12d';
    final templateId = 'template_iirvwma';
    final userId = 'lH7EHu57eiNcJcW1U';
    Random random = Random();
    String no = (1000 + random.nextInt(9000)).toString();
    final url = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    final response = await http.post(url,
        headers: {
          'origin': 'http:localhost',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'service_id': serviceId,
          'template_id': templateId,
          'user_id': userId,
          'template_params': {
            'user_name': name,
            //'user_subject': subject,
            'user_message': no.toString(),
            'sender_email': email,
          }
        }));
    print(no);
    print(email);
    GlobalVariable.otp = no.toString();
    // print(GlobalVariables.otp);
    Get.to(() => ForgotPasswordOtpscreen());
    print(response.statusCode);
  }

  void verifyOTP(BuildContext context, String otp) async {
    if (GlobalVariable.otp == otp) {
      // Show loading snackbar
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );

      try {
        final usersRef = FirebaseFirestore.instance.collection('Users');

        // Find the user document by email
        final querySnapshot = await usersRef
            .where('email', isEqualTo: email.text.trim())
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          final userDoc = querySnapshot.docs.first;

          // Update the password field
          await usersRef.doc(userDoc.id).update({
            'password': newpassword.text.trim(),
          });

          Navigator.pop(context); // Remove the loading dialog

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Password updated successfully!')),
          );

          // Clear OTP fields
          for (var controller in otpControllers) {
            controller.clear();
          }

          Get.to(() => Loginscreen()); // Navigate to login
        } else {
          Navigator.pop(context); // Remove the loading dialog

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Email not found. Please try again.')),
          );
        }
      } catch (error) {
        Navigator.pop(context); // Remove the loading dialog

        print("Failed to update password: $error");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Something went wrong. Please try again.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid OTP. Please try again.')),
      );
    }
  }
}
