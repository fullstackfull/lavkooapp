/// Which of the lists that a page asks for one after another stands on it now. What still comes for an earlier one belongs to a heading,
/// a filter or a talk the customer has left since, and is put aside.
class NewestList {
  int _number = 0;

  /// The list that [page] is a part of. The first page begins another one.
  int askedFor({required int page}) => page == 1 ? ++_number : _number;

  bool isStill(int list) => list == _number;
}
