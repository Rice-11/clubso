/// CLUBSO Edge AI Content Moderator.
///
/// Plug-and-play content moderation for text and images.
///
/// ## Quick Start
///
/// ```dart
/// import 'package:clubso/edge/tflite_moderator/tflite_moderator.dart';
///
/// // Text check
/// if (await Moderator.containsRestrictedText(userInput)) {
///   // Block the content
/// }
///
/// // Image check
/// final result = await Moderator.scanImage(imageFile);
/// if (!result.isApproved) {
///   // Flag the image
/// }
/// ```
library;

export 'moderator.dart';
export 'moderation_result.dart';
export 'moderator_provider.dart';
