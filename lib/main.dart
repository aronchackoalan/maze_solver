import 'package:flutter/material.dart';
import 'maze_page.dart';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const MazePage(),
    ));