import 'package:flutter/material.dart';

import '../bloc/password_flow_cubit.dart';
import 'password_flow_page.dart';

/// Gate shown while `must_change_password` is true: the 3-step OTP flow,
/// no back navigation. After success the user is signed out and sent to login.
class ChangePasswordRequiredPage extends StatelessWidget {
  const ChangePasswordRequiredPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const PasswordFlowPage(mode: PasswordFlowMode.change, forced: true);
}
