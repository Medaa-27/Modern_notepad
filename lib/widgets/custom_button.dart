import 'package:flutter/material.dart';

class CustomButton extends StatefulWidget {
  final String text;
  final Future<void> Function()? onPressed;
  final bool isPrimary;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isPrimary = true,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  bool isLoading = false;

  Future<void> handlePressed() async {
    if (widget.onPressed == null || isLoading) return;
    setState(() {
      isLoading = true;
    });
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading || widget.onPressed == null ? null : handlePressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: widget.isPrimary ? Colors.blue : Colors.grey,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(widget.text, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}