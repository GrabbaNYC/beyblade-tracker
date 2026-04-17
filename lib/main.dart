import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: BeybleConstants.supabaseUrl,
    anonKey: BeybleConstants.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: BeybladeApp()));
}
