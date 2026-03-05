import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/login/login.dart';
import 'package:rcourier_service/otp/otp_screen.dart';

class SignupController extends GetxController {
  TextEditingController name = TextEditingController();
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController phone_no = TextEditingController();
  TextEditingController address = TextEditingController();
  String selectedValue = 'User';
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
    Get.to(() => OtpScreen());
    print(response.statusCode);
  }

  // void addUserToFirestore() async {
  //   if (name.text.isEmpty ||
  //       email.text.isEmpty ||
  //       password.text.isEmpty ||
  //       address.text.isEmpty) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(content: Text('Please enter all fields')),
  //     );
  //     return;
  //   }

  //   await FirebaseFirestore.instance.collection('Users').add({
  //     'name': name.text,
  //     'email': email.text,
  //     'password': password.text,
  //     'address': address.text,
  //     'user type': selectedValue,
  //   });

  //   ScaffoldMessenger.of(context).showSnackBar(
  //     SnackBar(content: Text('User added to Firestore')),
  //   );
  // }

  void verifyOTP(BuildContext context, String otp) async {
    if (GlobalVariable.otp == otp) {
      try {
        // Reference to Users collection
        CollectionReference users =
            FirebaseFirestore.instance.collection('Users');

        // Add user to Firestore
        await users.add({
          'name': name.text,
          'email': email.text,
          'password': password.text,
          'phoneNo': phone_no.text,
          'address': address.text,
          'user type': selectedValue,
        });

        print(' User added to database');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User added')),
        );

        // Navigate to login or home screen
        Get.to(() => Loginscreen());
        for (var controller in otpControllers) {
          controller.clear();
        }
      } catch (error) {
        print("Failed to add user: $error");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving user data. Please try again.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid OTP. Please try again.')),
      );
    }
  }
}
