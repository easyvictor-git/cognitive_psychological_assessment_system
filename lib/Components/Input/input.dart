import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

TextStyle labelTextStyle = const TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w500,
  color: AppColors.textMain,
  height: 1.2,
);

const TextStyle requiredTextStyle = TextStyle(
  fontSize: 14,
  color: Color.fromRGBO(255, 59, 48, 1),
  height: 1.2,
);

TextStyle hintTextStyle = const TextStyle(
  fontSize: 14,
  color: AppColors.textSub,
  height: 1.2,
);

class CustomInput extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? initValue;
  final String? label;
  final double? labelWidth;
  final double? inputWidth;
  final bool required;
  final String? hintText;
  final String? unit;
  final bool? enable;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;
  final Function(String) onChanged;

  const CustomInput({
    super.key,
    this.controller,
    this.focusNode,
    this.initValue,
    this.label,
    this.labelWidth,
    this.inputWidth,
    this.required = false,
    this.hintText,
    this.unit,
    this.enable,
    this.inputFormatters,
    this.suffix,
    required this.onChanged,
  });

  @override
  State<CustomInput> createState() => _CustomInputState();
}

class _CustomInputState extends State<CustomInput> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();

    if (widget.initValue != null && _controller.text.isEmpty) {
      _controller.text = widget.initValue!;
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget input = Stack(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(
              width: 1,
              color: const Color.fromRGBO(0, 0, 0, 0.08),
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            enabled: widget.enable,
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: hintTextStyle,
              hintMaxLines: 1,
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
            textAlign: TextAlign.start,
            style: labelTextStyle,
            inputFormatters: widget.inputFormatters,
            onChanged: widget.onChanged,
          ),
        ),
        if (widget.suffix != null)
          Positioned(
            top: 0,
            bottom: 0,
            right: 6,
            child: Center(child: widget.suffix!),
          ),
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (widget.label != null)
          Container(
            width: widget.labelWidth,
            margin: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Text(widget.label!, style: labelTextStyle),
                if (widget.required)
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Text('*', style: requiredTextStyle),
                  ),
              ],
            ),
          ),
        widget.inputWidth != null
            ? SizedBox(width: widget.inputWidth, child: input)
            : Flexible(child: input),
        if (widget.unit != null)
          Container(
            margin: const EdgeInsets.only(left: 6),
            child: Text(widget.unit!, style: labelTextStyle),
          ),
      ],
    );
  }
}
