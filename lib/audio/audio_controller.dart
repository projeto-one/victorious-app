import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/models.dart';
import '../data/repository.dart';

/// Um único player para o app inteiro: o áudio continua tocando quando a pessoa
/// sai da tela do devocional, até ela pausar ou o áudio terminar.
class AudioController extends ChangeNotifier {
  AudioController._() {
    _player.positionStream.listen(_onPosition);
    _player.durationStream.listen((d) {
      if (d != null) {
        duration = d;
        notifyListeners();
      }
    });
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        _saveNow(0);
        _player.pause();
        _player.seek(Duration.zero);
      }
      notifyListeners();
    });
  }
  static final AudioController I = AudioController._();

  final AudioPlayer _player = AudioPlayer();

  /// Devocional carregado no player (null = nenhum).
  Devotional? current;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool loading = false;
  bool error = false;
  int _lastSaved = 0;
  Future<void>? _loadingFuture;

  bool get playing => _player.playing;
  bool get ready => current != null && !loading && !error;
  bool isCurrent(Devotional d) => current?.id == d.id;

  /// Mostra o mini-player quando há um áudio carregado que já começou a tocar.
  bool get showMini => current != null && !error && (playing || position > Duration.zero);

  /// Carrega o áudio do devocional, se ainda não for o atual.
  Future<void> load(Devotional d) {
    if (isCurrent(d) && !error) return _loadingFuture ?? Future.value();
    return _loadingFuture = _load(d);
  }

  Future<void> _load(Devotional d) async {
    final url = d.audioUrl;
    if (current != null) _saveNow(position.inSeconds);
    await _player.stop();
    current = d;
    position = Duration.zero;
    duration = Duration(seconds: d.durationSeconds ?? 0);
    error = false;
    if (url == null || url.isEmpty) {
      loading = false;
      notifyListeners();
      return;
    }
    loading = true;
    notifyListeners();
    try {
      final img = d.imageUrl;
      final savedF = Repo.I.positionFor(d.id).catchError((_) => 0);
      final dur = await _player.setAudioSource(AudioSource.uri(
        Uri.parse(url),
        tag: MediaItem(
          id: d.id,
          title: d.title,
          artist: 'VICTORIOUS',
          album: d.verseRef ?? 'Devocional',
          artUri: (img != null && img.isNotEmpty) ? Uri.parse(img) : null,
        ),
      ));
      if (dur != null) duration = dur;
      final saved = await savedF;
      if (saved > 5 && (dur == null || saved < dur.inSeconds - 5)) {
        await _player.seek(Duration(seconds: saved));
        position = Duration(seconds: saved);
      }
      _lastSaved = position.inSeconds;
    } catch (_) {
      error = true;
    }
    loading = false;
    notifyListeners();
  }

  static bool _askedNotification = false;

  Future<void> play() async {
    // No Android 13+, o player da tela de bloqueio precisa da permissão de notificações.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && !_askedNotification) {
      _askedNotification = true;
      try {
        final st = await Permission.notification.status;
        if (!st.isGranted && !st.isPermanentlyDenied) await Permission.notification.request();
      } catch (_) {}
    }
    // play() só termina quando o áudio para; não esperar, para a tela responder na hora.
    unawaited(_player.play());
  }

  Future<void> pause() async {
    await _player.pause();
    _saveNow(position.inSeconds);
  }

  Future<void> toggle() => playing ? pause() : play();

  Future<void> seek(Duration to) => _player.seek(to);

  /// Para e esconde o mini-player (ex.: ao sair da conta).
  Future<void> stop() async {
    if (current != null) _saveNow(position.inSeconds);
    await _player.stop();
    current = null;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
  }

  void _onPosition(Duration p) {
    position = p;
    if ((p.inSeconds - _lastSaved).abs() >= 10) _saveNow(p.inSeconds);
    notifyListeners();
  }

  void _saveNow(int seconds) {
    final d = current;
    if (d == null) return;
    _lastSaved = seconds;
    Repo.I.savePosition(d.id, seconds).catchError((_) {});
  }
}
