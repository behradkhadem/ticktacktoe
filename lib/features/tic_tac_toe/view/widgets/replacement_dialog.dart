import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/game_bloc.dart';
import '../../model/data/game_status.dart';

Future<bool> confirmReplacement(BuildContext context, String action) async {
  final bloc = context.read<GameBloc>();
  if (!bloc.state.isReady) return false;
  final session = bloc.state.session;
  if (session?.status != GameStatus.inProgress) return true;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text('$action?'),
      content: const Text(
        'The current game will appear in History as Abandoned.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_replacement'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed == true &&
      context.mounted &&
      ModalRoute.isCurrentOf(context) == true &&
      bloc.state.isReady &&
      bloc.state.session == session;
}
