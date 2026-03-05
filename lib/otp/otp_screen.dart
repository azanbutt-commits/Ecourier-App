// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:rcourier_service/sign_up/signup_controller.dart';

// class OtpScreen extends StatefulWidget {
//   const OtpScreen({super.key});

//   @override
//   State<OtpScreen> createState() => _OtpScreenState();
// }

// class _OtpScreenState extends State<OtpScreen> {
//   SignupController controller = Get.put(SignupController());
//   bool isLoading = false;

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text('OTP Verification'),
//         centerTitle: true,
//       ),
//       body: Padding(
//         padding: EdgeInsets.symmetric(horizontal: 20),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             // OTP Verification title
//             Text(
//               'OTP Verification',
//               style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
//             ),
//             SizedBox(height: 10),
//             Text(
//               'Enter the OTP sent to your email.',
//               textAlign: TextAlign.center,
//               style: TextStyle(fontSize: 16, color: Colors.grey[700]),
//             ),
//             SizedBox(height: 40),

//             // OTP Input Fields (4 Digits)
//             Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: List.generate(4, (index) {
//                 return Container(
//                   margin: EdgeInsets.symmetric(horizontal: 5),
//                   width: 60,
//                   height: 60,
//                   child: TextField(
//                     controller: controller.otpControllers[index],
//                     focusNode: controller.focusNodes[index],
//                     keyboardType: TextInputType.number,
//                     maxLength: 1,
//                     textAlign: TextAlign.center,
//                     style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
//                     onChanged: (value) {
//                       if (value.isNotEmpty) {
//                         if (index < controller.otpControllers.length - 1) {
//                           controller.focusNodes[index + 1]
//                               .requestFocus(); // Move to next
//                         } else {
//                           controller.focusNodes[index]
//                               .unfocus(); // Hide keyboard
//                         }
//                       } else if (value.isEmpty && index > 0) {
//                         controller.focusNodes[index - 1]
//                             .requestFocus(); // Move back
//                       }
//                     },
//                     decoration: InputDecoration(
//                       counterText: "",
//                       filled: true,
//                       fillColor: Colors.white,
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(10),
//                         borderSide: BorderSide(color: Colors.black),
//                       ),
//                     ),
//                   ),
//                 );
//               }),
//             ),

//             SizedBox(height: 30),
//             GestureDetector(
//               onTap: () async {
//                 setState(() {
//                   isLoading = true;
//                 });

//                 String otp = controller.otpControllers
//                     .map((controller) => controller.text)
//                     .join();

//                 controller.verifyOTP(context, otp);

//                 setState(() {
//                   isLoading = false;
//                 });
//               },
//               child: Container(
//                 width: 300,
//                 height: 50,
//                 decoration: BoxDecoration(
//                   color: Colors.blue,
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: Center(
//                   child: isLoading
//                       ? SizedBox(
//                           width: 24,
//                           height: 24,
//                           child: CircularProgressIndicator(
//                             color: Colors.white,
//                             strokeWidth: 2.5,
//                           ),
//                         )
//                       : Text(
//                           'Verify',
//                           style: TextStyle(color: Colors.white),
//                         ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//************************************************** */

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/sign_up/signup_controller.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  SignupController controller = Get.put(SignupController());
  bool isLoading = false;

  Timer? _timer;
  int _secondsRemaining = 30;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _secondsRemaining = 30;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        setState(() {
          _canResend = true;
        });
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

//*************************************************** */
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
    print(GlobalVariable.otp);
    // Get.to(() => OtpScreen());
    print(response.statusCode);
  }

//*************************************************** */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'OTP Verification',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white, size: 30),
        backgroundColor: Colors.indigo,
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'OTP Verification',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              'Enter the OTP sent to your email.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            SizedBox(height: 40),

            // OTP Input Fields
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  margin: EdgeInsets.symmetric(horizontal: 5),
                  width: 60,
                  height: 60,
                  child: TextField(
                    controller: controller.otpControllers[index],
                    focusNode: controller.focusNodes[index],
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        if (index < controller.otpControllers.length - 1) {
                          controller.focusNodes[index + 1].requestFocus();
                        } else {
                          controller.focusNodes[index].unfocus();
                        }
                      } else if (value.isEmpty && index > 0) {
                        controller.focusNodes[index - 1].requestFocus();
                      }
                    },
                    decoration: InputDecoration(
                      counterText: "",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                );
              }),
            ),

            SizedBox(height: 20),

            // Resend OTP or Countdown
            _canResend
                ? GestureDetector(
                    onTap: () {
                      sendEmail(
                        email: GlobalVariable.user_email,
                        name: '',
                        subject: '',
                      );
                      // controller.sendOtp(); // call your resend method here
                      _startCountdown(); // restart the timer
                    },
                    child: Text(
                      'Resend OTP',
                      style: TextStyle(
                        color: Colors.indigo,
                        // decoration: TextDecoration.underline,
                        fontSize: 16,
                      ),
                    ),
                  )
                : Text(
                    'Resend OTP in $_secondsRemaining sec',
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),

            SizedBox(height: 30),

            // Verify Button
            GestureDetector(
              onTap: () async {
                setState(() {
                  isLoading = true;
                });

                String otp = controller.otpControllers
                    .map((controller) => controller.text)
                    .join();

                controller.verifyOTP(context, otp);

                setState(() {
                  isLoading = false;
                });
              },
              child: Container(
                width: 300,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.indigo,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          'Verify',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
