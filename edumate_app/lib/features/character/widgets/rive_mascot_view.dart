import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

import '../models/character_state.dart';

abstract final class MascotRiveAssets {
  static const String? defaultAssetPath = null;
  static const String stateMachineName = 'MascotStateMachine';
  static const String stateInputName = 'state';
  static const String facingInputName = 'facing';
  static const String positionXInputName = 'positionX';
  static const String positionYInputName = 'positionY';
}

class RiveMascotView extends StatefulWidget {
  final String assetPath;
  final CharacterState state;
  final Offset position;
  final bool facingLeft;
  final bool animate;

  const RiveMascotView({
    super.key,
    required this.assetPath,
    required this.state,
    required this.position,
    required this.facingLeft,
    required this.animate,
  });

  @override
  State<RiveMascotView> createState() => _RiveMascotViewState();
}

class _RiveMascotViewState extends State<RiveMascotView> {
  StateMachineController? _stateMachine;
  SMINumber? _stateInput;
  SMINumber? _facingInput;
  SMINumber? _positionXInput;
  SMINumber? _positionYInput;

  @override
  void didUpdateWidget(covariant RiveMascotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyInputs();
  }

  @override
  void dispose() {
    _stateMachine?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RiveAnimation.asset(
      widget.assetPath,
      fit: BoxFit.contain,
      onInit: _initializeStateMachine,
      placeHolder: const SizedBox.expand(),
    );
  }

  void _initializeStateMachine(Artboard artboard) {
    _stateMachine?.dispose();
    final controller = StateMachineController.fromArtboard(
      artboard,
      MascotRiveAssets.stateMachineName,
    );
    if (controller == null) {
      throw FlutterError(
        'Rive mascot asset "${widget.assetPath}" must contain the '
        '"${MascotRiveAssets.stateMachineName}" state machine.',
      );
    }

    artboard.addController(controller);
    _stateMachine = controller;
    _stateInput = _requiredInput(controller, MascotRiveAssets.stateInputName);
    _facingInput = _requiredInput(controller, MascotRiveAssets.facingInputName);
    _positionXInput =
        _requiredInput(controller, MascotRiveAssets.positionXInputName);
    _positionYInput =
        _requiredInput(controller, MascotRiveAssets.positionYInputName);
    _applyInputs();
  }

  SMINumber _requiredInput(StateMachineController controller, String name) {
    final input = controller.getNumberInput(name);
    if (input == null) {
      throw FlutterError(
        'Rive mascot state machine is missing the number input "$name".',
      );
    }
    return input;
  }

  void _applyInputs() {
    final stateInput = _stateInput;
    final facingInput = _facingInput;
    final positionXInput = _positionXInput;
    final positionYInput = _positionYInput;
    final stateMachine = _stateMachine;
    if (stateInput == null ||
        facingInput == null ||
        positionXInput == null ||
        positionYInput == null ||
        stateMachine == null) {
      return;
    }

    stateInput.value = widget.state.riveStateValue.toDouble();
    facingInput.value = widget.facingLeft ? -1 : 1;
    positionXInput.value = widget.position.dx;
    positionYInput.value = widget.position.dy;
    stateMachine.isActive = widget.animate;
  }
}
