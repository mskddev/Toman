import 'package:dicebear_core/dicebear_core.dart';
import 'package:dicebear_styles/dicebear_styles.dart' as styles;
void main() {
  final style = Style.parse(styles.glyphs);
  var avatar = Avatar(style, {'seed': 'Guest'});
  print(avatar.svg.substring(0, 100));
}
