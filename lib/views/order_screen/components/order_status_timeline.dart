import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';

/// One stage of an order.
class OrderStage {
  const OrderStage({
    required this.title,
    required this.icon,
    required this.done,
    this.current = false,
  });

  final String title;
  final IconData icon;
  final bool done;
  final bool current;
}

/// The four stages of an order, drawn as a line that fills in.
///
/// The stages used to be four rows with a tick on the ones that had happened,
/// which read as a list of facts rather than as an order moving forward. Here
/// the line grows into each finished stage, the stage that is happening now
/// pulses once as it appears, and the ones still ahead stay hollow.
///
/// Every animation is one-shot: nothing repeats, so the screen still settles
/// (a repeating animation would hang every test that waits for it).
class OrderStatusTimeline extends StatelessWidget {
  const OrderStatusTimeline({Key? key, required this.stages}) : super(key: key);

  final List<OrderStage> stages;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        for (int i = 0; i < stages.length; i++)
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Duration(milliseconds: 260 + (i * 120)),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double t, Widget? child) {
              return Opacity(
                opacity: t,
                child: Transform.translate(
                    offset: Offset(0, (1 - t) * 10), child: child),
              );
            },
            child: _Stage(
              stage: stages[i],
              isLast: i == stages.length - 1,
            ),
          ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage({Key? key, required this.stage, required this.isLast})
      : super(key: key);

  final OrderStage stage;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color colour = stage.done
        ? brandColor
        : stage.current
            ? accentColor
            : const Color(0xFFCBD3D3);
    final bool filled = stage.done || stage.current;

    return SizedBox(
      // A fixed height per stage: the connector is drawn below the circle, and
      // a line that has to stretch to fit its neighbours needs the row to know
      // its height before it lays out (an intrinsic pass has no finite height,
      // which is what broke the first version).
      height: 58,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 44,
            child: Column(
              children: <Widget>[
                // The current stage arrives with a small pop; finished and
                // future stages just sit there.
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: stage.current ? 0.7 : 1, end: 1),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (BuildContext context, double s, Widget? child) =>
                      Transform.scale(scale: s, child: child),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: filled ? colour : whiteColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: colour, width: 2),
                    ),
                    child: Icon(
                      stage.done ? Icons.done : stage.icon,
                      size: 16,
                      color: filled ? whiteColor : colour,
                    ),
                  ),
                ),
                if (!isLast)
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 24),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeInOut,
                    builder: (BuildContext context, double h, Widget? _) =>
                        Container(
                      width: 2,
                      height: h,
                      // The line is drawn all the way down, grey where the
                      // order has not reached yet, so the stages read as one
                      // path instead of separate dots.
                      color: stage.done
                          ? brandColor
                          : const Color(0xFFDDE3E3),
                    ),
                  ),
              ],
            ),
          ),
          10.widthBox,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                stage.title,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight:
                      stage.current ? FontWeight.w700 : FontWeight.w500,
                  color: stage.done || stage.current ? inkColor : fontGrey,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
