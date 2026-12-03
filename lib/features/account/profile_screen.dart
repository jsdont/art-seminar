import 'dart:io';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/routes.dart';
import 'about_screen.dart';
import 'account_model.dart';
import 'demo_account_repository.dart';
import 'profile_camera.dart';

part 'profile_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.camera = const ProfileCamera()});
  final ProfileCamera camera;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}
