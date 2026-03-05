import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/admin/admin.dart';
import 'package:rcourier_service/driver_dashboard/kdriver_dashboard.dart';
import 'package:rcourier_service/driver_info/driver_info.dart';
import 'package:rcourier_service/forgot_password/forgot_password.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/parcel_info/parcel_info.dart';
import 'package:rcourier_service/sign_up/sign_up.dart';

class Loginscreen extends StatefulWidget {
  const Loginscreen({super.key});

  @override
  State<Loginscreen> createState() => _LoginscreenState();
}

class _LoginscreenState extends State<Loginscreen> {
  // NotificationServices notificationServices = NotificationServices();
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  bool obscurePassword = true;

  // Future<void> login(
  //     BuildContext context, String email, String password) async {
  //   if (email.isEmpty || password.isEmpty) {
  //     Get.snackbar("Error", "Please enter both email and password",
  //         backgroundColor: Colors.red, colorText: Colors.white);
  //     return;
  //   }

  //   try {
  //     // Check if the user exists in Firestore collection "Users"
  //     QuerySnapshot querySnapshot = await FirebaseFirestore.instance
  //         .collection('Users')
  //         .where('email', isEqualTo: email)
  //         .limit(1)
  //         .get();

  //     if (querySnapshot.docs.isNotEmpty) {
  //       var userData = querySnapshot.docs.first.data() as Map<String, dynamic>;

  //       if (userData['password'] == password) {
  //         // ✅ Get user type
  //         String userType = userData['user type'] ?? 'Unknown';

  //         // ✅ Print or use the type
  //         print("User type: $userType");

  //         // Optional: show in UI
  //         Get.snackbar("Success", "Login Successful as $userType!",
  //             backgroundColor: Colors.green, colorText: Colors.white);

  //         if (userType == "Users") {
  //           // Navigate to Users screen
  //           // Get.off(() => UserDashboard());
  //         } else if (userType == "Driver") {
  //           // Navigate to Driver screen
  //           Get.off(() => DriverInfoscreen());
  //         }
  //       } else {
  //         Get.snackbar("Error", "Incorrect password",
  //             backgroundColor: Colors.red, colorText: Colors.white);
  //       }
  //     } else {
  //       Get.snackbar("Error", "No account found with this email",
  //           backgroundColor: Colors.red, colorText: Colors.white);
  //     }
  //   } catch (e) {
  //     Get.snackbar("Login Failed", "Something went wrong. Please try again.",
  //         backgroundColor: Colors.red, colorText: Colors.white);
  //   }
  // }

  Future<void> login(
      BuildContext context, String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      Get.snackbar("Error", "Please enter both email and password",
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    if (email == 'admin@gmail.com' && password == "admin@123") {
      Get.to(() => Admin());
      return;
    }
    try {
      // Check if the user exists in Firestore collection "Users"
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        var doc = querySnapshot.docs.first;
        var userData = doc.data() as Map<String, dynamic>;

        if (userData['password'] == password) {
          // ✅ Get user type and doc ID
          String userType = userData['user type'] ?? 'Unknown';
          String docId = doc.id;

          print("User type: $userType");
          print("User document ID: $docId");
          GlobalVariable.user_id = docId;
          print(GlobalVariable.user_id);
          Get.snackbar("Success", "Login Successful as $userType!",
              backgroundColor: Colors.green, colorText: Colors.white);

          if (userType == "User") {
            // Navigate to Users screen
            Get.to(() => ParcelInfoscreen());
            // Get.to(() => UserDashboardscreen());
          } else if (userType == "Driver") {
            String userId = querySnapshot.docs.first.id;

            // Check if the driver data exists for this userId
            QuerySnapshot driverSnapshot = await FirebaseFirestore.instance
                .collection('drivers')
                .where('user_id', isEqualTo: userId)
                .limit(1)
                .get();

            if (driverSnapshot.docs.isNotEmpty) {
              var driverData =
                  driverSnapshot.docs.first.data() as Map<String, dynamic>;
              String status = driverData['user_type'] ?? 'unverify';
              print(driverData['user_type']);
              if (status == 'verify') {
                Get.snackbar("Access Granted", "User exists and is verified.",
                    backgroundColor: Colors.green, colorText: Colors.white);
                // Optionally navigate to driver dashboard
                Get.to(() => KdriverDashboardscreen());
                // Get.off(() => DriverDashboard());
              } else {
                Get.snackbar(
                    "Pending Verification", "User exists but is not verified.",
                    backgroundColor: Colors.orange, colorText: Colors.white);
              }
            } else {
              Get.snackbar(
                  "Driver Info Missing", "User does not have driver info yet.",
                  backgroundColor: Colors.red, colorText: Colors.white);
              // Optional: Navigate to info input screen
              Get.off(() => DriverInfoscreen());
            }
          }

          // else if (userType == "Driver") {
          //   // Pass docId to driver screen if needed
          //   Get.to(() => DriverInfoscreen());
          // }
        } else {
          Get.snackbar("Error", "Incorrect password",
              backgroundColor: Colors.red, colorText: Colors.white);
        }
      } else {
        Get.snackbar("Error", "No account found with this email",
            backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      print("Login Error: $e");
      Get.snackbar("Login Failed", "Something went wrong. Please try again.",
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: double.infinity, height: 40),
              Image.asset(
                'assets/images/delivery.png',
                width: 150,
                height: 150,
                fit: BoxFit.cover,
              ),
              Text(
                'FastSupply',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30),
              ),
              SizedBox(height: 20),
              Container(
                width: 350,
                height: 60,
                child: TextFormField(
                  controller: email,
                  decoration: InputDecoration(
                    hintText: 'Enter email',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Container(
                width: 350,
                height: 60,
                child: TextFormField(
                  obscureText: obscurePassword,
                  controller: password,
                  decoration: InputDecoration(
                    hintText: 'Enter password',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Get.to(() => ForgotPasswordscreen());
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Forgot Password",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  login(context, email.text, password.text);
                  // loginUser(context, email.text, password.text);
                },
                child: Container(
                  width: 360,
                  height: 50,
                  decoration: BoxDecoration(
                      color: Colors.indigo,
                      borderRadius: BorderRadius.circular(10)),
                  child: Center(
                    child: Text(
                      'Log In',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                      onTap: () {
                        // notificationServices.Getdevicetoken().then((value) {
                        //   print("devices token");
                        //   print(value);
                        // });
                        // notificationServices.firebaseinit();
                      },
                      child: Text("Don't have account? ")),
                  GestureDetector(
                    onTap: () {
                      Get.to(() => SignUpscreen());
                    },
                    child: Text(
                      'Sign up',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo),
                    ),
                  )
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
