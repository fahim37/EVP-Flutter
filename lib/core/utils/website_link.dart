/// The "own website" link has been stored under several names: the website
/// uses "Others", older app versions used "Company", "Website" or "Portfolio".
/// Everything is read, and "Others" is written, so a link added in one place
/// is no longer dropped when the profile is edited in the other.
const websiteLinkLabel = 'Others';

const _websiteLabels = {
  'others',
  'other',
  'website',
  'company',
  'company website',
  'portfolio',
  'portfolio website',
};

bool isWebsiteLink(String? label) =>
    _websiteLabels.contains(label?.trim().toLowerCase());
