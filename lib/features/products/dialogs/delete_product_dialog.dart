import 'package:ideal_store/main.dart';
import 'package:ideal_store/utils/navigator.dart';

class DeleteProductDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Delete Product"),
      content: Text("Are you sure you want to delete this product?"),
      actions: [
        ElevatedButton(
          child: Text("Confirm"),
          onPressed: () {
            navigator.back(true);
          },
        ),
        ElevatedButton(
          child: Text("Cancel"),
          onPressed: () {
            navigator.back(false);
          },
        ),
      ],
    );
  }
}
