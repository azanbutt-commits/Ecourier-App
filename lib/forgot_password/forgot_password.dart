// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/widgets.dart';
// import 'package:get/get.dart';
// import 'package:rcourier_service/forgot_password/forgot_password_controller.dart';
// import 'package:rcourier_service/sign_up/signup_controller.dart';

// class ForgotPasswordscreen extends StatefulWidget {
//   const ForgotPasswordscreen({super.key});

//   @override
//   State<ForgotPasswordscreen> createState() => _ForgotPasswordscreenState();
// }

// class _ForgotPasswordscreenState extends State<ForgotPasswordscreen> {
//   //SignupController controller = Get.put(SignupController());
//   ForgotPasswordController controller = Get.put(ForgotPasswordController());
//   bool obscurePassword = true;
//   var isLoading = false.obs;

//   // TextEditingController email = TextEditingController();
//   // TextEditingController newpassword = TextEditingController();
//   @override
//   void initState() {
//     super.initState();
//     controller.email.clear();
//     controller.newpassword.clear();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         automaticallyImplyLeading: false,
//         title: Center(
//           child: Text('Forgot Password'),
//         ),
//       ),
//       body: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           SizedBox(
//             width: double.infinity,
//           ),
//           Text(
//             'Enter Email Address',
//             style: TextStyle(
//               fontWeight: FontWeight.bold,
//               fontSize: 20,
//             ),
//           ),
//           SizedBox(height: 20),
//           Container(
//             width: 350,
//             decoration: BoxDecoration(),
//             child: TextFormField(
//               controller: controller.email,
//               decoration: InputDecoration(
//                 hintText: 'Enter email',
//                 border:
//                     OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//                 contentPadding:
//                     EdgeInsets.symmetric(horizontal: 12, vertical: 18),
//               ),
//             ),
//           ),
//           SizedBox(height: 20),
//           Container(
//             width: 350,
//             decoration: BoxDecoration(),
//             child: TextFormField(
//               obscureText: obscurePassword,
//               controller: controller.newpassword,
//               validator: (value) {
//                 if (value == null || value.isEmpty) {
//                   return 'Password is required';
//                 } else if (value.length < 8) {
//                   return 'Password must be at least 8 characters';
//                 } else if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
//                   return 'Include at least one special character';
//                 }
//                 return null;
//               },
//               decoration: InputDecoration(
//                 hintText: 'Enter new password',
//                 border:
//                     OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//                 contentPadding:
//                     EdgeInsets.symmetric(horizontal: 12, vertical: 18),
//                 suffixIcon: IconButton(
//                   icon: Icon(
//                     obscurePassword ? Icons.visibility_off : Icons.visibility,
//                   ),
//                   onPressed: () {
//                     setState(() {
//                       obscurePassword = !obscurePassword;
//                     });
//                   },
//                 ),
//               ),
//             ),
//           ),
//           SizedBox(height: 20),
//           GestureDetector(
//             onTap: () async {
//               if (controller.email.text.isEmpty ||
//                   controller.newpassword.text.isEmpty) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                       content: Text('Please enter your email or password')),
//                 );
//                 return;
//               }

//               setState(() => isLoading = true);

//               final existingUser = await FirebaseFirestore.instance
//                   .collection('Users')
//                   .where('email', isEqualTo: controller.email.text)
//                   .get();

//               setState(() => isLoading = false);

//               if (existingUser.docs.isNotEmpty) {
//                 controller.sendEmail(
//                     name: '', email: controller.email.text, subject: '');
//                 // Navigate or do something
//               } else {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text('Email Not found')),
//                 );
//               }
//             },

//             // onTap: () async {
//             //   // String email = email.tex;

//             //   if (controller.email.text.isEmpty ||
//             //       controller.newpassword.text.isEmpty) {
//             //     ScaffoldMessenger.of(context).showSnackBar(
//             //       SnackBar(
//             //           content: Text('Please enter your email or password')),
//             //     );
//             //     return;
//             //   }

//             //   // Check Firestore for existing email
//             //   final existingUser = await FirebaseFirestore.instance
//             //       .collection('Users')
//             //       .where('email', isEqualTo: controller.email.text)
//             //       .get();

//             //   if (existingUser.docs.isNotEmpty) {
//             //     // Email exists — proceed with password reset or next step
//             //     controller.sendEmail(
//             //         name: '', email: controller.email.text, subject: '');

//             //     // Example: Navigate to reset password screen or send reset link
//             //     // Get.to(() => ResetPasswordScreen());
//             //   } else {
//             //     ScaffoldMessenger.of(context).showSnackBar(
//             //       SnackBar(content: Text('Email Not found')),
//             //     );
//             //     // Email does not exist
//             //   }
//             // },
//             child: Center(
//               child: isLoading
//                   ? SizedBox(
//                       width: 24,
//                       height: 24,
//                       child: CircularProgressIndicator(
//                         valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
//                         strokeWidth: 2,
//                       ),
//                     )
//                   : Text(
//                       'Forgot Password',
//                       style: TextStyle(color: Colors.white),
//                     ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//************************************* */
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/forgot_password/forgot_password_controller.dart';

class ForgotPasswordscreen extends StatefulWidget {
  const ForgotPasswordscreen({super.key});

  @override
  State<ForgotPasswordscreen> createState() => _ForgotPasswordscreenState();
}

class _ForgotPasswordscreenState extends State<ForgotPasswordscreen> {
  ForgotPasswordController controller = Get.put(ForgotPasswordController());

  bool obscurePassword = true;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    controller.email.clear();
    controller.newpassword.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.indigo,
        automaticallyImplyLeading: false,
        title: Center(
          child: Text(
            'Forgot Password',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TextFormField(
              controller: controller.email,
              decoration: InputDecoration(
                hintText: 'Enter email',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              ),
            ),
            SizedBox(height: 20),
            TextFormField(
              obscureText: obscurePassword,
              controller: controller.newpassword,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password is required';
                } else if (value.length < 8) {
                  return 'Password must be at least 8 characters';
                } else if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
                  return 'Include at least one special character';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'Enter new password',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                suffixIcon: IconButton(
                  icon: Icon(
                    obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      obscurePassword = !obscurePassword;
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 30),
            GestureDetector(
              onTap: () async {
                if (controller.email.text.isEmpty ||
                    controller.newpassword.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Please enter your email or password')),
                  );
                  return;
                }

                setState(() => isLoading = true);

                final existingUser = await FirebaseFirestore.instance
                    .collection('Users')
                    .where('email', isEqualTo: controller.email.text)
                    .get();

                setState(() => isLoading = false);

                if (existingUser.docs.isNotEmpty) {
                  controller.sendEmail(
                      name: '', email: controller.email.text, subject: '');
                  // You can navigate to another screen or show success message
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Email Not found')),
                  );
                }
              },
              child: Container(
                width: 360,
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
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Forgot Password',
                          style: TextStyle(color: Colors.white, fontSize: 16),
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
