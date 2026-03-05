import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rcourier_service/global_variable/global_variable.dart';
import 'package:rcourier_service/login/login.dart';
import 'package:rcourier_service/sign_up/signup_controller.dart';

class SignUpscreen extends StatefulWidget {
  const SignUpscreen({super.key});

  @override
  State<SignUpscreen> createState() => _SignUpscreenState();
}

class _SignUpscreenState extends State<SignUpscreen> {
  final SignupController controller = Get.put(SignupController());
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  bool isLoading = false;
  bool obscurePassword = true;

  String? selectedCity;
  String? selectedRole;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/delivery.png',
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                ),
                Text(
                  "Create an Account",
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),

                // Name
                Container(
                  width: 350,
                  height: 70,
                  child: TextFormField(
                    controller: controller.name,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Name is required';
                      } else if (!RegExp(r"^[a-zA-Z ]+$").hasMatch(value)) {
                        return 'Only letters and spaces allowed';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter name',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    ),
                  ),
                ),

                // Email
                Container(
                  width: 350,
                  height: 80,
                  child: TextFormField(
                    controller: controller.email,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Email is required';
                      } else if (!value.endsWith('@gmail.com')) {
                        return 'Email must end with @gmail.com';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter email',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    ),
                  ),
                ),

                // Password
                Container(
                  width: 350,
                  height: 80,
                  child: TextFormField(
                    obscureText: obscurePassword,
                    controller: controller.password,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Password is required';
                      } else if (!RegExp(
                              r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$')
                          .hasMatch(value)) {
                        return 'Must be 8+ chars, include upper, lower, number & symbol';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter strong password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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

                // Phone Number
                Container(
                  width: 350,
                  height: 80,
                  child: TextFormField(
                    keyboardType: TextInputType.phone,
                    controller: controller.phone_no,
                    maxLength: 10,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Phone number is required';
                      }
                      final pattern = RegExp(r'^[0-9]{10}$');
                      if (!pattern.hasMatch(value)) {
                        return 'Enter 10-digit number (e.g. 3001234567)';
                      }
                      return null;
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter Phone No',
                      prefixText: '+92 ',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    ),
                  ),
                ),

                // City Dropdown
                Container(
                  width: 350,
                  height: 70,
                  child: DropdownButtonFormField<String>(
                    value: selectedCity,
                    validator: (value) =>
                        value == null ? 'Please select your city' : null,
                    onChanged: (value) {
                      setState(() {
                        selectedCity = value;
                        controller.address.text = value!;
                      });
                    },
                    items: ['Islamabad', 'Rawalpindi']
                        .map((city) => DropdownMenuItem(
                              value: city,
                              child: Text(city),
                            ))
                        .toList(),
                    decoration: InputDecoration(
                      hintText: 'Select city',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    ),
                  ),
                ),

                SizedBox(height: 10),

                // User Type Dropdown
                Container(
                  width: 350,
                  height: 70,
                  child: DropdownButtonFormField<String>(
                    value: selectedRole,
                    validator: (value) =>
                        value == null ? 'Please select user type' : null,
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedRole = newValue!;
                        controller.selectedValue = newValue;
                      });
                    },
                    items: <String>['User', 'Driver']
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    decoration: InputDecoration(
                      hintText: 'Select user type',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                    ),
                  ),
                ),

                // Sign Up Button
                GestureDetector(
                  onTap: () async {
                    if (formKey.currentState!.validate()) {
                      setState(() {
                        isLoading = true;
                      });

                      final existingUser = await FirebaseFirestore.instance
                          .collection('Users')
                          .where('email',
                              isEqualTo: controller.email.text.trim())
                          .get();

                      if (existingUser.docs.isNotEmpty) {
                        setState(() => isLoading = false);
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text('Email Exists'),
                            content: Text(
                                'This email is already registered. Please use another.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text('OK'),
                              ),
                            ],
                          ),
                        );
                      } else {
                        await controller.sendEmail(
                          name: controller.name.text,
                          email: controller.email.text,
                          subject: '',
                        );
                        GlobalVariable.user_email = controller.email.text;
                        setState(() => isLoading = false);
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Please correct the highlighted errors'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: Container(
                    width: 360,
                    height: 50,
                    margin: EdgeInsets.only(top: 15),
                    decoration: BoxDecoration(
                      color: Colors.indigo,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: isLoading
                          ? CircularProgressIndicator(color: Colors.white)
                          : Text(
                              'Sign Up',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 16),
                            ),
                    ),
                  ),
                ),

                SizedBox(height: 20),

                // Login Redirect
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Already have account? "),
                    GestureDetector(
                      onTap: () {
                        Get.to(() => Loginscreen());
                      },
                      child: Text(
                        'Login',
                        style: TextStyle(
                            color: Colors.indigo,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
