import '../../core/router/app_routes.dart';
import '../../core/theme/nikkoo_colors.dart';
import '../models/customer_showcase_models.dart';

/// Curated sample content for Phase 2 customer showroom pages.
/// Note: Sample projects and testimonial previews are explicitly labeled as sample content in the UI.
abstract final class NikkooSampleCatalog {
  static const String heroImage = 'assets/images/hero_curtains.jpg';
  static const String curtainsImage = 'assets/images/cat_curtains.jpg';
  static const String romanBlindsImage = 'assets/images/cat_roman_blinds.jpg';
  static const String pvcBlindsImage = 'assets/images/cat_pvc_blinds.jpg';
  static const String woodenBlindsImage = 'assets/images/cat_wooden_blinds.jpg';
  static const String loungeImage = 'assets/images/inspiration_lounge.jpg';

  static const ProductCategoryDetail curtains = ProductCategoryDetail(
    id: 'curtains',
    route: AppRoutes.curtains,
    categoryLabel: 'Curtains',
    title: 'Tailored Curtains & Sheer Drapery',
    heroSubtitle:
        'Sample Collection — Soft linen sheers, triple-weave room darkeners, and architectural wave pleats stitched to your exact window height.',
    heroImageAsset: curtainsImage,
    accentColor: NikkooColors.pastelPink,
    introduction:
        'Curtains shape the light, acoustics, and warmth of a room more than any other finish. At Nikkoo, we bring full-width fabric books to your home so you can see how each weave responds to your room’s natural daylight before tailoring begins.',
    variations: <ProductVariation>[
      ProductVariation(
        name: 'Sheer & Voile Curtains',
        summary: 'Diffuses harsh glare while preserving daylight views and gentle airflow.',
        badgeColor: NikkooColors.softSkyBlue,
      ),
      ProductVariation(
        name: 'Blackout & Dim-Out Drapery',
        summary: 'Dense triple-weave or lined fabrics for restful sleep and media rooms.',
        badgeColor: NikkooColors.lavender,
      ),
      ProductVariation(
        name: 'Ripple-Fold / Wave Pleats',
        summary: 'Continuous S-curve folds gliding effortlessly on concealed ceiling tracks.',
        badgeColor: NikkooColors.pastelPink,
      ),
      ProductVariation(
        name: 'Pinch Pleat & Eyelet Styles',
        summary: 'Classic tailored headings suited for decorative rods or formal dining rooms.',
        badgeColor: NikkooColors.butterYellow,
      ),
    ],
    featuresAndBenefits: <String>[
      'Custom-stitched drop lengths with weighted hems for a clean, floor-kissing drape.',
      'Dual-track layering options combining daytime sheers with evening privacy panels.',
      'Optional motorized track compatibility for tall double-height windows.',
      'Sample consultation includes exact laser-assisted width and ceiling-drop measurement.',
    ],
    fabricMaterialInfo:
        'Sample specification range: Belgian-style linen blends (180–260 GSM) for airy living spaces, textured cotton-poly slubs for everyday durability, and 320+ GSM triple-weave blackout weaves with optional thermal lining.',
    availableFinishes: <ColorFinishOption>[
      ColorFinishOption(name: 'Warm Ivory', color: NikkooColors.warmWhite, finishNote: 'Matte linen weave'),
      ColorFinishOption(name: 'Blush Mist', color: NikkooColors.pastelPink, finishNote: 'Soft slub texture'),
      ColorFinishOption(name: 'Sage Leaf', color: NikkooColors.sageGreen, finishNote: 'Brushed cotton blend'),
      ColorFinishOption(name: 'Dusk Lavender', color: NikkooColors.lavender, finishNote: 'Dim-out weave'),
      ColorFinishOption(name: 'Sandstone Peach', color: NikkooColors.lightPeach, finishNote: 'Textured plain'),
    ],
    suitableRooms: <String>[
      'Living Rooms',
      'Master Bedrooms',
      'Guest Suites',
      'Dining Areas',
      'Balcony Sliders',
    ],
    maintenanceInstructions: <String>[
      'Vacuum lightly once a month using a soft upholstery brush attachment.',
      'Follow fabric-specific care tags: most poly-linen blends support gentle cold wash.',
      'Dry-clean weighted lined blackout panels to preserve pleat memory and interlining.',
      'Steam lightly while hanging to relax transit creases after installation.',
    ],
    inspirationImages: <InspirationImage>[
      InspirationImage(
        assetPath: heroImage,
        caption: 'Sample — Sheer ivory drapery paired with full-height linen side panels.',
        roomTag: 'Living Room',
      ),
      InspirationImage(
        assetPath: curtainsImage,
        caption: 'Sample — Sage pleated blackout curtains framing a sunlit bedroom.',
        roomTag: 'Bedroom',
      ),
      InspirationImage(
        assetPath: loungeImage,
        caption: 'Sample — Layered drapery and blinds in a calm pastel lounge.',
        roomTag: 'Lounge',
      ),
    ],
  );

  static const ProductCategoryDetail romanBlinds = ProductCategoryDetail(
    id: 'roman-blinds',
    route: AppRoutes.romanBlinds,
    categoryLabel: 'Roman Blinds',
    title: 'Soft-Fold Roman Blinds',
    heroSubtitle:
        'Sample Collection — The warmth of tailored fabric in a compact, clean-lined silhouette ideal for recessed windows and study nooks.',
    heroImageAsset: romanBlindsImage,
    accentColor: NikkooColors.lavender,
    introduction:
        'Roman blinds offer the tactile softness of drapery without taking up floor space beneath the sill. Raised with smooth bead-chain or concealed cord-lock mechanisms, each blind stacks into crisp, even pleats.',
    variations: <ProductVariation>[
      ProductVariation(
        name: 'Classic Flat Fold',
        summary: 'Clean modern panels that lie flat when lowered and stack neatly upward.',
        badgeColor: NikkooColors.lavender,
      ),
      ProductVariation(
        name: 'Soft Relaxed / Hobbled Fold',
        summary: 'Gentle cascading curves adding tailored softness to classic bedrooms.',
        badgeColor: NikkooColors.pastelPink,
      ),
      ProductVariation(
        name: 'Blackout-Lined Roman Shades',
        summary: 'Bonded cotton or blackout backing for light control and UV protection.',
        badgeColor: NikkooColors.sageGreen,
      ),
    ],
    featuresAndBenefits: <String>[
      'Space-saving fit inside window recesses, over study desks, or beside beds.',
      'Velcro-mounted headrail allows easy removal for periodic cleaning.',
      'Child-safe chain tensioners or cordless spring-assist lift options.',
      'Custom pattern-matched seams for striped or woven textures.',
    ],
    fabricMaterialInfo:
        'Sample specification range: Structured cotton-linen, textured jacquards, and light-filtering weaves reinforced with aluminum battens and white or blackout cotton lining.',
    availableFinishes: <ColorFinishOption>[
      ColorFinishOption(name: 'Oatmeal Cream', color: NikkooColors.softCream, finishNote: 'Natural slub'),
      ColorFinishOption(name: 'Soft Lavender', color: NikkooColors.lavender, finishNote: 'Matte cotton'),
      ColorFinishOption(name: 'Butter Silk', color: NikkooColors.butterYellow, finishNote: 'Warm weave'),
      ColorFinishOption(name: 'Cloud Blue', color: NikkooColors.softSkyBlue, finishNote: 'Fine twill'),
    ],
    suitableRooms: <String>[
      'Home Offices & Studies',
      'Bedrooms',
      'Window Seats & Nooks',
      'Compact Guest Rooms',
    ],
    maintenanceInstructions: <String>[
      'Dust folds weekly with a microfiber duster or low-suction vacuum brush.',
      'Spot-clean minor marks gently with lukewarm water and mild detergent.',
      'Detach fabric via the top hook-and-loop rail for professional dry cleaning.',
    ],
    inspirationImages: <InspirationImage>[
      InspirationImage(
        assetPath: romanBlindsImage,
        caption: 'Sample — Oatmeal & muted lavender Roman blind over a built-in window seat.',
        roomTag: 'Reading Nook',
      ),
      InspirationImage(
        assetPath: loungeImage,
        caption: 'Sample — Coordinated Roman blind and sheer curtain combination.',
        roomTag: 'Lounge',
      ),
      InspirationImage(
        assetPath: heroImage,
        caption: 'Sample — Soft neutral tones complementing natural timber floors.',
        roomTag: 'Living Space',
      ),
    ],
  );

  static const ProductCategoryDetail pvcBlinds = ProductCategoryDetail(
    id: 'pvc-blinds',
    route: AppRoutes.pvcBlinds,
    categoryLabel: 'PVC Blinds',
    title: 'Moisture-Safe PVC Blinds',
    heroSubtitle:
        'Sample Collection — Wipe-clean, warp-resistant slats engineered for kitchens, bathrooms, utility balconies, and humid climates.',
    heroImageAsset: pvcBlindsImage,
    accentColor: NikkooColors.softSkyBlue,
    introduction:
        'High-humidity spaces demand window treatments that look crisp without absorbing steam or splashes. Nikkoo PVC blinds pair smooth matte finishes with durable rust-free hardware for effortless daily care.',
    variations: <ProductVariation>[
      ProductVariation(
        name: '25mm & 50mm PVC Venetian',
        summary: 'Precision tilt slats giving instant control over glare and privacy.',
        badgeColor: NikkooColors.softSkyBlue,
      ),
      ProductVariation(
        name: 'Waterproof Vertical PVC',
        summary: 'Ideal for wide utility doors and sunlit balcony openings.',
        badgeColor: NikkooColors.sageGreen,
      ),
      ProductVariation(
        name: 'Smooth Matte & Woodgrain PVC',
        summary: 'Clean modern whites or subtle textured grain without moisture swelling.',
        badgeColor: NikkooColors.butterYellow,
      ),
    ],
    featuresAndBenefits: <String>[
      '100% water-resistant slats that will not warp, peel, or mildew in humid rooms.',
      'Non-porous surface wipes clean in seconds after kitchen cooking splashes.',
      'UV-stabilized pigments resist yellowing in bright west-facing windows.',
      'Includes matching pelmet valance to conceal the top mounting rail.',
    ],
    fabricMaterialInfo:
        'Sample specification range: Rigid lead-free extruded PVC slats (25mm / 50mm width) paired with powder-coated steel headrails and UV-resistant braided lift cords.',
    availableFinishes: <ColorFinishOption>[
      ColorFinishOption(name: 'Chalk White', color: NikkooColors.warmWhite, finishNote: 'Satin matte'),
      ColorFinishOption(name: 'Sky Mist', color: NikkooColors.softSkyBlue, finishNote: 'Smooth matte'),
      ColorFinishOption(name: 'Pebble Cream', color: NikkooColors.softCream, finishNote: 'Subtle grain'),
      ColorFinishOption(name: 'Pale Sage', color: NikkooColors.sageGreen, finishNote: 'Matte finish'),
    ],
    suitableRooms: <String>[
      'Kitchens',
      'Bathrooms & Powder Rooms',
      'Utility & Laundry Areas',
      'Covered Balconies',
    ],
    maintenanceInstructions: <String>[
      'Close slats flat and wipe with a damp microfiber cloth and mild soap.',
      'Rinse with a clean damp cloth and dry to keep hardware spotless.',
      'Avoid abrasive scouring pads or harsh solvent cleaners on matte slats.',
    ],
    inspirationImages: <InspirationImage>[
      InspirationImage(
        assetPath: pvcBlindsImage,
        caption: 'Sample — Clean white & sky-tinted PVC blinds over a bright kitchen sink.',
        roomTag: 'Kitchen',
      ),
      InspirationImage(
        assetPath: loungeImage,
        caption: 'Sample — Crisp horizontal lines paired with soft plaster walls.',
        roomTag: 'Sunroom',
      ),
      InspirationImage(
        assetPath: woodenBlindsImage,
        caption: 'Sample — Precision slat tilt control for afternoon glare.',
        roomTag: 'Dining Corner',
      ),
    ],
  );

  static const ProductCategoryDetail woodenBlinds = ProductCategoryDetail(
    id: 'wooden-blinds',
    route: AppRoutes.woodenBlinds,
    categoryLabel: 'Wooden Blinds',
    title: 'Architectural Wooden Blinds',
    heroSubtitle:
        'Sample Collection — Hand-selected basswood and faux-wood slats with optional cloth ladder tapes for rich architectural warmth.',
    heroImageAsset: woodenBlindsImage,
    accentColor: NikkooColors.lightPeach,
    introduction:
        'Natural wooden blinds bring organic grain and structured daylight control into living rooms, studies, and dining spaces. Tilt the slats slightly to bounce warm light onto the ceiling while keeping street views private.',
    variations: <ProductVariation>[
      ProductVariation(
        name: '50mm Kiln-Dried Basswood',
        summary: 'Lightweight genuine timber slats prized for smooth grain and crisp closure.',
        badgeColor: NikkooColors.lightPeach,
      ),
      ProductVariation(
        name: '35mm Slim Timber Slats',
        summary: 'Refined scale suited for narrower casement windows and study bays.',
        badgeColor: NikkooColors.butterYellow,
      ),
      ProductVariation(
        name: 'Cotton-Taped Venetian Blinds',
        summary: 'Decorative woven ladder tapes hiding cord holes for a bespoke finish.',
        badgeColor: NikkooColors.sageGreen,
      ),
    ],
    featuresAndBenefits: <String>[
      'Fine daylight modulation without raising the entire blind.',
      'Natural insulating layer helping soften heat gain on sunny facades.',
      'Coordinated timber bottom rail, tassels, and return-side valance.',
      'Optional motorized tilt upgrade for large multi-panel bays.',
    ],
    fabricMaterialInfo:
        'Sample specification range: Sustainably sourced kiln-dried basswood slats (35mm / 50mm) sealed with low-VOC matte lacquer or stained finishes, plus optional 25mm woven cotton ladder tapes.',
    availableFinishes: <ColorFinishOption>[
      ColorFinishOption(name: 'Warm Honey Oak', color: NikkooColors.lightPeach, finishNote: 'Natural stain'),
      ColorFinishOption(name: 'Alabaster Wash', color: NikkooColors.warmWhite, finishNote: 'Painted matte'),
      ColorFinishOption(name: 'Golden Birch', color: NikkooColors.butterYellow, finishNote: 'Clear grain'),
      ColorFinishOption(name: 'Smoked Walnut', color: NikkooColors.charcoalMuted, finishNote: 'Deep satin'),
    ],
    suitableRooms: <String>[
      'Dining Rooms',
      'Living Rooms',
      'Home Libraries & Studies',
      'Executive Suites',
    ],
    maintenanceInstructions: <String>[
      'Tilt slats closed and dust regularly with a dry microfiber cloth or wool duster.',
      'Use a barely damp cloth for fingerprints, then wipe dry immediately.',
      'Avoid soaking timber slats; choose PVC blinds for high-steam bathrooms.',
    ],
    inspirationImages: <InspirationImage>[
      InspirationImage(
        assetPath: woodenBlindsImage,
        caption: 'Sample — Light-oak wooden blinds casting warm afternoon bands in a dining room.',
        roomTag: 'Dining Room',
      ),
      InspirationImage(
        assetPath: loungeImage,
        caption: 'Sample — Warm timber tones balanced with airy sheer drapery.',
        roomTag: 'Living Lounge',
      ),
      InspirationImage(
        assetPath: romanBlindsImage,
        caption: 'Sample — Cozy sunlit nook styled with natural textures.',
        roomTag: 'Study',
      ),
    ],
  );

  static const List<ProductCategoryDetail> allCategories = <ProductCategoryDetail>[
    curtains,
    romanBlinds,
    pvcBlinds,
    woodenBlinds,
  ];

  static const List<FeaturedDesignItem> featuredDesigns = <FeaturedDesignItem>[
    FeaturedDesignItem(
      title: 'Cloud Linen Double-Layer Drapery',
      category: 'Curtains',
      route: AppRoutes.curtains,
      description: 'Sample — Full-height ivory sheer paired with weighted blush-linen blackout panels.',
      imageAsset: heroImage,
      accentColor: NikkooColors.pastelPink,
      swatches: [NikkooColors.warmWhite, NikkooColors.pastelPink, NikkooColors.sageGreen],
    ),
    FeaturedDesignItem(
      title: 'Oatmeal Soft-Fold Roman Shade',
      category: 'Roman Blinds',
      route: AppRoutes.romanBlinds,
      description: 'Sample — Crisp recessed window fold with cotton blackout lining for quiet studies.',
      imageAsset: romanBlindsImage,
      accentColor: NikkooColors.lavender,
      swatches: [NikkooColors.softCream, NikkooColors.lavender, NikkooColors.butterYellow],
    ),
    FeaturedDesignItem(
      title: 'Honey Oak 50mm Timber Blinds',
      category: 'Wooden Blinds',
      route: AppRoutes.woodenBlinds,
      description: 'Sample — Architectural basswood slats with warm satin grain for dining spaces.',
      imageAsset: woodenBlindsImage,
      accentColor: NikkooColors.lightPeach,
      swatches: [NikkooColors.lightPeach, NikkooColors.butterYellow, NikkooColors.charcoalMuted],
    ),
  ];

  static const List<SampleProjectItem> sampleProjects = <SampleProjectItem>[
    SampleProjectItem(
      title: 'Sunlit Living Room Sheer & Linen Pair',
      category: 'Curtains',
      roomType: 'Living Room',
      summary: 'Sample showcase — Ceiling-recessed wave track with daytime sheer and dusk-linen outer panels.',
      imageAsset: heroImage,
      accentColor: NikkooColors.pastelPink,
    ),
    SampleProjectItem(
      title: 'Calm Sage Bedroom Blackout Drapery',
      category: 'Curtains',
      roomType: 'Bedroom',
      summary: 'Sample showcase — Triple-weave blackout curtains tailored to floor-kissing height.',
      imageAsset: curtainsImage,
      accentColor: NikkooColors.sageGreen,
    ),
    SampleProjectItem(
      title: 'Window Seat Soft Roman Shades',
      category: 'Roman Blinds',
      roomType: 'Study Nook',
      summary: 'Sample showcase — Inside-recess Roman blinds with lavender-oatmeal texture.',
      imageAsset: romanBlindsImage,
      accentColor: NikkooColors.lavender,
    ),
    SampleProjectItem(
      title: 'Bright Kitchen Moisture-Safe PVC Blinds',
      category: 'PVC Blinds',
      roomType: 'Kitchen',
      summary: 'Sample showcase — Wipe-clean sky & chalk PVC slats over a terrazzo sink counter.',
      imageAsset: pvcBlindsImage,
      accentColor: NikkooColors.softSkyBlue,
    ),
    SampleProjectItem(
      title: 'Afternoon Light Wooden Blinds',
      category: 'Wooden Blinds',
      roomType: 'Dining Room',
      summary: 'Sample showcase — Light-oak 50mm slats filtering golden hour glare.',
      imageAsset: woodenBlindsImage,
      accentColor: NikkooColors.lightPeach,
    ),
    SampleProjectItem(
      title: 'Layered Drapery & Blinds Lounge',
      category: 'Curtains',
      roomType: 'Lounge',
      summary: 'Sample showcase — Coordinating sheer drapery and tailored blinds in one unified palette.',
      imageAsset: loungeImage,
      accentColor: NikkooColors.butterYellow,
    ),
  ];

  static const List<SampleTestimonialItem> sampleTestimonials = <SampleTestimonialItem>[
    SampleTestimonialItem(
      quote:
          '“Sample preview: Having the fabric swatch books brought right to our living room windows made picking the exact sheer tone effortless.”',
      label: 'Sample Homeowner Story — Living Room Curtains',
      contextTag: 'Sample Content',
      accentColor: NikkooColors.pastelPink,
    ),
    SampleTestimonialItem(
      quote:
          '“Sample preview: Every window was measured down to the millimetre, and the Roman blinds fit inside our study recess without any light gaps.”',
      label: 'Sample Homeowner Story — Roman Blinds',
      contextTag: 'Sample Content',
      accentColor: NikkooColors.lavender,
    ),
    SampleTestimonialItem(
      quote:
          '“Sample preview: The kitchen PVC blinds wipe clean in seconds, and the wooden blinds in our dining area completely transformed the afternoon light.”',
      label: 'Sample Homeowner Story — Kitchen & Dining Blinds',
      contextTag: 'Sample Content',
      accentColor: NikkooColors.sageGreen,
    ),
  ];

  static const List<FaqItem> faqs = <FaqItem>[
    FaqItem(
      question: 'Is the home consultation really free?',
      answer:
          'Yes. Our specialist brings fabric and blind swatch samples to your home, measures every window, and prepares a clear itemised quotation with zero obligation.',
    ),
    FaqItem(
      question: 'Why doesn’t Nikkoo offer instant online checkout?',
      answer:
          'Curtains and blinds look and fit best when measured accurately on-site and matched against your room’s actual wall colour and daylight. Our consultation-first process prevents sizing mistakes and fabric surprises.',
    ),
    FaqItem(
      question: 'Which areas do you currently serve?',
      answer:
          'Sample coverage: Currently structured for doorstep consultations and installation across Bengaluru and nearby residential communities.',
    ),
    FaqItem(
      question: 'How long does stitching and installation take after quote approval?',
      answer:
          'Sample timeline: Custom blinds and tailored curtains typically take 7–14 working days depending on fabric selection, track type, and window count.',
    ),
    FaqItem(
      question: 'Can I combine curtains and blinds on the same window?',
      answer:
          'Yes. Many clients pair inside-recess Roman or wooden blinds with ceiling-mounted sheer curtains for layered softness and daylight control.',
    ),
  ];
}
