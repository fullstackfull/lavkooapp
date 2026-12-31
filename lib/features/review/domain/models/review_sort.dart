/// In which order the shop is asked for the reviews of a product. An older shop knows none of them and answers the newest first.
enum ReviewSort {
  newest('newest', 'newest_first'),
  mostStars('most_stars', 'most_stars_first'),
  fewestStars('fewest_stars', 'fewest_stars_first'),
  withPhotos('with_photos', 'with_photos_first');

  const ReviewSort(this.asked, this.label);

  final String asked;
  final String label;
}
