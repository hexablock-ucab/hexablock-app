import 'fit_presentation.dart';
import 'lines_presentation.dart';
import 'merge_presentation.dart';
import 'sort_presentation.dart';
import 'variant_presentation.dart';

/// The presentation of every game, by game id: the one place of layer 4 a new
/// variant is added to.
Map<String, VariantPresentation> variantPresentations() => {
  'hexa-lines': linesPresentation(),
  'hexa-fit': fitPresentation(),
  'hexa-sort': sortPresentation(),
  'hexa-merge': mergePresentation(),
};
