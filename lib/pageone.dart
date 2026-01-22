import 'package:flutter/material.dart';

class PageOne extends StatefulWidget {
  const PageOne({super.key});

  @override
  State<PageOne> createState() => _PageOneState();
}

class _PageOneState extends State<PageOne> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'โปรแกรมคัดกรองผู้เข้ารับบริการสุขภาพทางเลือก การอบสมุนไพร',
          style: TextStyle(fontSize: 24, color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 2, 118, 6),
      ),
      body: const Center(child: Text('Welcome to Page One!')),
    );
  }
}
