import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'account_model.dart';
import 'demo_account_repository.dart';

part 'login_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
