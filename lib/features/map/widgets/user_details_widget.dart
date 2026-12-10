import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';

class UserDetailsWidget extends StatefulWidget {
  final String name;
  final String contactNumber;
  final String type;

  const UserDetailsWidget({super.key, required this.name, required this.contactNumber, required this.type});

  @override
  State<UserDetailsWidget> createState() => _UserDetailsWidgetState();
}

class _UserDetailsWidgetState extends State<UserDetailsWidget> {
  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (parcelController){
      return Padding(padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeSmall),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text('${widget.type.tr} ${'info'.tr}',style: textSemiBold.copyWith(color: Theme.of(context).primaryColor),)),
            Flexible(child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children:  [

                const SizedBox(width: Dimensions.paddingSizeSmall),
                Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(widget.name,
                  style: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge,color: Theme.of(context).primaryColorDark),
                  overflow: TextOverflow.ellipsis),
                  Text(widget.contactNumber,
                  style: textMedium.copyWith(fontSize: Dimensions.fontSizeSmall,color: Theme.of(context).hintColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ))
          ],
        ))
        ],
      ));
    });
  }
}
