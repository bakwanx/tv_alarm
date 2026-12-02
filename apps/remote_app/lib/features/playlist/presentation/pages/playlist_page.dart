import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/snackbars.dart';
import '../../../tv_control/presentation/cubit/tv_status_cubit.dart';
import '../cubit/playlist_cubit.dart';
import '../widgets/add_video_sheet.dart';
import '../widgets/playlist_tile.dart';

class PlaylistPage extends StatelessWidget {
  const PlaylistPage({super.key});

  static Future<void> addVideo(BuildContext context, {String? link}) async {
    final playlist = context.read<PlaylistCubit>();
    final added = await AddVideoSheet.show(context, initialLink: link);
    if (added == true) {
      await playlist.load();
      if (context.mounted) {
        context.showMessage('Added to your wake-up playlist');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => addVideo(context),
        icon: const Icon(Icons.add_link_rounded),
        label: const Text('Add video'),
      ),
      body: BlocConsumer<PlaylistCubit, PlaylistState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, state) => context.showMessage(state.message!),
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: context.read<PlaylistCubit>().load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar.large(
                  title: const Text('Playlist'),
                  actions: [
                    if (state.items.isNotEmpty)
                      IconButton(
                        tooltip: 'Preview on TV',
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        onPressed: context.read<TvStatusCubit>().testAlarm,
                      ),
                  ],
                ),
                if (state.status == PlaylistStatus.ready &&
                    state.items.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        '${state.items.length} '
                        '${state.items.length == 1 ? 'video' : 'videos'} · '
                        'played top to bottom, then repeated. '
                        'Drag to reorder, swipe to remove.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ...switch (state.status) {
                  PlaylistStatus.loading => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  PlaylistStatus.failure => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: MessageView(
                        icon: Icons.cloud_off_rounded,
                        title: 'Could not load the playlist',
                        message: state.failure?.message,
                        action: FilledButton.tonal(
                          onPressed: context.read<PlaylistCubit>().load,
                          child: const Text('Try again'),
                        ),
                      ),
                    ),
                  ],
                  PlaylistStatus.ready when state.items.isEmpty => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: MessageView(
                        icon: Icons.queue_music_rounded,
                        title: 'Your playlist is empty',
                        message:
                            'Add YouTube videos to wake up to. They play in '
                            'order whenever an alarm rings.',
                      ),
                    ),
                  ],
                  PlaylistStatus.ready => [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverReorderableList(
                        itemCount: state.items.length,
                        onReorder: context.read<PlaylistCubit>().move,
                        proxyDecorator: (child, _, _) => Material(
                          type: MaterialType.transparency,
                          child: child,
                        ),
                        itemBuilder: (context, index) {
                          final item = state.items[index];
                          return Padding(
                            key: ValueKey(item.id),
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Dismissible(
                              key: ValueKey('dismiss-${item.id}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(Icons.delete_outline_rounded),
                              ),
                              onDismissed: (_) =>
                                  context.read<PlaylistCubit>().remove(item),
                              child: PlaylistTile(item: item, index: index),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                },
              ],
            ),
          );
        },
      ),
    );
  }
}
