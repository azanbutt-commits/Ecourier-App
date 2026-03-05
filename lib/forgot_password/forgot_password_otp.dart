import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/forgot_password/forgot_password_controller.dart';

class ForgotPasswordOtpscreen extends StatefulWidget {
  const ForgotPasswordOtpscreen({super.key});

  @override
  State<ForgotPasswordOtpscreen> createState() =>
      _ForgotPasswordOtpscreenState();
}

class _ForgotPasswordOtpscreenState extends State<ForgotPasswordOtpscreen> {
  ForgotPasswordController controller = Get.put(ForgotPasswordController());
  bool isLoading = false;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('OTP Verification'),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // OTP Verification title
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

            // OTP Input Fields (4 Digits)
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
                          controller.focusNodes[index + 1]
                              .requestFocus(); // Move to next
                        } else {
                          controller.focusNodes[index]
                              .unfocus(); // Hide keyboard
                        }
                      } else if (value.isEmpty && index > 0) {
                        controller.focusNodes[index - 1]
                            .requestFocus(); // Move back
                      }
                    },
                    decoration: InputDecoration(
                      counterText: "",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.black),
                      ),
                    ),
                  ),
                );
              }),
            ),

            SizedBox(height: 30),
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
                  color: Colors.blue,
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
