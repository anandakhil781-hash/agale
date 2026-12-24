import '../models/catalog_models.dart';

/// Structured initial sample catalogue & gallery dataset kept strictly separate from UI widgets.
abstract final class InitialCatalogDataset {
  static const List<ProductCategoryModel> categories = <ProductCategoryModel>[
    ProductCategoryModel(
      id: 'cat-curtains',
      slug: 'curtains',
      name: 'Curtains',
      description: 'Sheer voiles, linen blends, and blackout drapery tailored to window drop.',
      sortOrder: 1,
    ),
    ProductCategoryModel(
      id: 'cat-roman-blinds',
      slug: 'roman-blinds',
      name: 'Roman Blinds',
      description: 'Soft-fold fabric blinds designed for recessed windows and study nooks.',
      sortOrder: 2,
    ),
    ProductCategoryModel(
      id: 'cat-pvc-blinds',
      slug: 'pvc-blinds',
      name: 'PVC Blinds',
      description: 'Moisture-resistant slatted blinds engineered for kitchens and utility spaces.',
      sortOrder: 3,
    ),
    ProductCategoryModel(
      id: 'cat-wooden-blinds',
      slug: 'wooden-blinds',
      name: 'Wooden Blinds',
      description: 'Kiln-dried timber blinds for architectural daylight control.',
      sortOrder: 4,
    ),
  ];

  static const List<CatalogProduct> products = <CatalogProduct>[
    CatalogProduct(
      id: 'prod-curtain-ivory-sheer',
      slug: 'cloud-linen-sheer-curtain',
      category: 'curtains',
      categoryName: 'Curtains',
      name: 'Cloud Linen Sheer Curtain',
      description:
          'Sample product — Airy daytime sheer woven to soften harsh afternoon glare while preserving bright natural interiors.',
      productType: 'Sheer Curtain',
      material: 'Belgian Linen-Poly Blend (190 GSM)',
      colour: 'Warm Ivory',
      colourHex: '#FFFDF9',
      finish: 'Matte Slub Weave',
      features: <String>[
        'Diffuses direct sunlight without darkening interiors',
        'Weighted bottom hem for clean floor-length fall',
        'Compatible with ripple-fold and pinch-pleat ceiling tracks',
      ],
      maintenanceInstructions: <String>[
        'Gentle cold wash or light upholstery vacuum monthly',
        'Hang slightly damp or steam lightly to relax transit creases',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Warm ivory sheer curtain in sunlit living room',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Layered sheer drapery in lounge',
          sortOrder: 1,
        ),
      ],
      displayOrder: 1,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-curtain-sage-blackout',
      slug: 'sage-mist-blackout-drapery',
      category: 'curtains',
      categoryName: 'Curtains',
      name: 'Sage Mist Blackout Drapery',
      description:
          'Sample product — Dense triple-weave bedroom curtain delivering restful light blocking and acoustic softness.',
      productType: 'Blackout Curtain',
      material: 'Triple-Weave Polyester-Cotton (330 GSM)',
      colour: 'Sage Leaf',
      colourHex: '#CFE2D4',
      finish: 'Brushed Matte',
      features: <String>[
        'Blocks street light and early-morning glare',
        'Thermal insulating weave helps keep bedrooms calmer',
        'Tailored double-pinch or ripple-fold pleat headings',
      ],
      maintenanceInstructions: <String>[
        'Dry clean to preserve pleat memory and blackout backing',
        'Brush lightly with a soft upholstery attachment',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Sage blackout curtains in bedroom',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Living room drape pairing inspiration',
          sortOrder: 1,
        ),
      ],
      displayOrder: 2,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-curtain-blush-dimout',
      slug: 'blush-velvet-dimout-drape',
      category: 'curtains',
      categoryName: 'Curtains',
      name: 'Blush Linen Dim-Out Drape',
      description:
          'Sample product — Warm pastel-blush textured drapery filtering up to 80% harsh glare for soft evening ambience.',
      productType: 'Dim-Out Curtain',
      material: 'Linen-Textured Polyester (280 GSM)',
      colour: 'Pastel Blush',
      colourHex: '#F8D7E0',
      finish: 'Soft Woven Texture',
      features: <String>[
        'Balances gentle daytime warmth with evening privacy',
        'Pairs effortlessly with ivory voile inner sheers',
        'Concealed stainless-steel glider compatibility',
      ],
      maintenanceInstructions: <String>[
        'Dry clean or delicate cold cycle without harsh bleach',
        'Steam gently from the reverse side',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Blush dim-out drapery in lounge',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Pleated drape close-up',
          sortOrder: 1,
        ),
      ],
      displayOrder: 3,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-roman-oatmeal-fold',
      slug: 'oatmeal-flat-fold-roman-blind',
      category: 'roman-blinds',
      categoryName: 'Roman Blinds',
      name: 'Oatmeal Flat-Fold Roman Blind',
      description:
          'Sample product — Compact inside-recess Roman shade with muted lavender contrast trim and smooth bead-chain lift.',
      productType: 'Flat-Fold Roman',
      material: 'Textured Cotton-Linen with Cotton Lining',
      colour: 'Oatmeal & Lavender',
      colourHex: '#E6DDF7',
      finish: 'Crisp Woven Matte',
      features: <String>[
        'Stacks into neat horizontal folds above the window sill',
        'Velcro-mounted headrail allows easy detachment for cleaning',
        'Optional blackout lining for bedroom light control',
      ],
      maintenanceInstructions: <String>[
        'Dust folds weekly with a microfiber wand',
        'Detach from Velcro headrail for professional dry cleaning',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_roman_blinds.jpg',
          altText: 'Oatmeal Roman blind over window seat',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Coordinated Roman blind and sheer curtain',
          sortOrder: 1,
        ),
      ],
      displayOrder: 4,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-roman-butter-relaxed',
      slug: 'butter-silk-relaxed-roman-shade',
      category: 'roman-blinds',
      categoryName: 'Roman Blinds',
      name: 'Butter Silk Relaxed Roman Shade',
      description:
          'Sample product — Gently draped relaxed-fold Roman blind ideal for sunlit bedrooms and cozy reading corners.',
      productType: 'Relaxed Roman',
      material: 'Soft Cotton-Silk Blend with Dim-Out Backing',
      colour: 'Butter Cream',
      colourHex: '#FBF0B8',
      finish: 'Subtle Satin Slub',
      features: <String>[
        'Soft cascading bottom curve softens square window frames',
        'Child-safe chain tensioner included as standard',
        'Custom pattern-aligned stitching',
      ],
      maintenanceInstructions: <String>[
        'Vacuum gently using a low-suction brush attachment',
        'Spot-clean minor marks with lukewarm water and mild soap',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Soft cream Roman shade in bright lounge',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/cat_roman_blinds.jpg',
          altText: 'Tailored Roman blind recess fit',
          sortOrder: 1,
        ),
      ],
      displayOrder: 5,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-pvc-sky-venetian',
      slug: 'sky-chalk-pvc-venetian-blind',
      category: 'pvc-blinds',
      categoryName: 'PVC Blinds',
      name: 'Sky & Chalk 25mm PVC Blind',
      description:
          'Sample product — Waterproof, wipe-clean PVC Venetian blind crafted for sunlit kitchens and humid spaces.',
      productType: '25mm PVC Venetian',
      material: 'Lead-Free UV-Stabilized Extruded PVC',
      colour: 'Sky Mist',
      colourHex: '#D7ECFA',
      finish: 'Smooth Satin Matte',
      features: <String>[
        '100% moisture-proof slats resist steam and warping',
        'Wipes clean effortlessly after kitchen cooking splashes',
        'Matching top pelmet valance conceals hardware',
      ],
      maintenanceInstructions: <String>[
        'Close slats flat and wipe with a damp cloth and mild soap',
        'Dry with a soft microfiber cloth; avoid abrasive pads',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_pvc_blinds.jpg',
          altText: 'Sky and chalk PVC blinds above kitchen sink',
          sortOrder: 0,
        ),
      ],
      displayOrder: 6,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-pvc-chalk-wide',
      slug: 'chalk-white-50mm-pvc-blind',
      category: 'pvc-blinds',
      categoryName: 'PVC Blinds',
      name: 'Chalk White 50mm PVC Blind',
      description:
          'Sample product — Wide 50mm moisture-safe slats giving a plantation-shutter look in bathrooms and utility balconies.',
      productType: '50mm PVC Venetian',
      material: 'Rigid UV-Stabilized Matte PVC',
      colour: 'Chalk White',
      colourHex: '#FFFDF9',
      finish: 'Matte Smooth',
      features: <String>[
        'Wide 50mm slats maximize outward view when tilted open',
        'Rust-resistant powder-coated steel headrail',
        'Will not peel, swell, or mildew in damp zones',
      ],
      maintenanceInstructions: <String>[
        'Wipe closed slats with warm water and mild dish soap',
        'Keep cords dry and dust-free',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_pvc_blinds.jpg',
          altText: 'Chalk white PVC Venetian blinds',
          sortOrder: 0,
        ),
      ],
      displayOrder: 7,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-wood-honey-oak',
      slug: 'honey-oak-basswood-blind',
      category: 'wooden-blinds',
      categoryName: 'Wooden Blinds',
      name: 'Honey Oak 50mm Basswood Blind',
      description:
          'Sample product — Architectural 50mm timber slats bringing warm grain and precision daylight control to dining spaces.',
      productType: '50mm Timber Venetian',
      material: 'Kiln-Dried Basswood Timber',
      colour: 'Honey Oak',
      colourHex: '#FCE1CE',
      finish: 'Low-VOC Satin Lacquer',
      features: <String>[
        'Fine slat tilt modulates glare without raising the blind',
        'Optional woven cotton ladder tapes conceal lift cords',
        'Coordinated solid timber bottom rail and pelmet',
      ],
      maintenanceInstructions: <String>[
        'Dust closed slats with a dry wool or microfiber duster',
        'Avoid soaking timber slats; spot-wipe and dry immediately',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_wooden_blinds.jpg',
          altText: 'Honey oak wooden blinds in dining room',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Warm architectural window styling',
          sortOrder: 1,
        ),
      ],
      displayOrder: 8,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-wood-alabaster-taped',
      slug: 'alabaster-taped-timber-blind',
      category: 'wooden-blinds',
      categoryName: 'Wooden Blinds',
      name: 'Alabaster Taped 35mm Wooden Blind',
      description:
          'Sample product — Slim-profile painted basswood slats paired with woven neutral ladder tapes for study bays.',
      productType: '35mm Taped Timber',
      material: 'Painted Kiln-Dried Basswood + Cotton Tape',
      colour: 'Alabaster Wash',
      colourHex: '#F9F4EC',
      finish: 'Painted Matte Lacquer',
      features: <String>[
        '35mm slat depth suits narrower window recesses',
        'Woven ladder tapes block pinholes of light',
        'Smooth dual-wand and cord tilt control',
      ],
      maintenanceInstructions: <String>[
        'Use a soft dry cloth or vacuum brush on slats and cloth tapes',
        'Keep clear of direct steam or bathroom splashes',
      ],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_wooden_blinds.jpg',
          altText: 'Architectural timber blinds',
          sortOrder: 0,
        ),
      ],
      displayOrder: 9,
      isActive: true,
    ),
    CatalogProduct(
      id: 'prod-curtain-archived-test',
      slug: 'archived-sample-velvet',
      category: 'curtains',
      categoryName: 'Curtains',
      name: 'Seasonal Sample Velvet (Inactive)',
      description: 'Inactive sample SKU verifying active/inactive catalogue filtering.',
      productType: 'Blackout Curtain',
      material: 'Cotton Velvet',
      colour: 'Charcoal',
      colourHex: '#23211E',
      finish: 'Plush Velvet',
      features: <String>['Seasonal archival entry'],
      maintenanceInstructions: <String>['Dry clean only'],
      images: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Seasonal curtain sample',
          sortOrder: 0,
        ),
      ],
      displayOrder: 99,
      isActive: false,
    ),
  ];

  static const List<GalleryProject> projects = <GalleryProject>[
    GalleryProject(
      id: 'proj-living-sheer-pair',
      slug: 'sample-sunlit-living-room-curtains',
      title: 'Sunlit Living Room Sheer & Linen Pair',
      description:
          'Sample showcase pairing ceiling-recessed ivory sheers with soft blush-linen side drapery for diffused daytime warmth.',
      category: 'curtains',
      roomType: 'Living Room',
      fabricDetails: 'Belgian linen-poly sheer (190 GSM) + dim-out side panels',
      colourDetails: 'Warm Ivory & Pastel Blush',
      beforePhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Sample baseline window framing before drapery layering',
          sortOrder: 0,
        ),
      ],
      afterPhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Sample finished sheer and linen living room drapery',
          sortOrder: 0,
        ),
      ],
      galleryImages: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Full living room drapery view',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Pleated drape close-up view',
          sortOrder: 1,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Lounge layering inspiration',
          sortOrder: 2,
        ),
      ],
      displayOrder: 1,
      isSample: true,
    ),
    GalleryProject(
      id: 'proj-bedroom-sage-blackout',
      slug: 'sample-sage-bedroom-blackout',
      title: 'Calm Sage Bedroom Blackout Drapery',
      description:
          'Sample showcase illustrating floor-kissing triple-weave sage blackout curtains tailored for restful sleep.',
      category: 'curtains',
      roomType: 'Master Bedroom',
      fabricDetails: '330 GSM triple-weave blackout fabric on concealed wave track',
      colourDetails: 'Sage Leaf & Soft Cream',
      beforePhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Sample bright daylight room prior to blackout layering',
          sortOrder: 0,
        ),
      ],
      afterPhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Sample finished sage blackout bedroom curtains',
          sortOrder: 0,
        ),
      ],
      galleryImages: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_curtains.jpg',
          altText: 'Bedroom sage drapery',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/hero_curtains.jpg',
          altText: 'Daylight sheer comparison',
          sortOrder: 1,
        ),
      ],
      displayOrder: 2,
      isSample: true,
    ),
    GalleryProject(
      id: 'proj-study-roman-nook',
      slug: 'sample-reading-nook-roman-blind',
      title: 'Reading Nook Soft-Fold Roman Shade',
      description:
          'Sample showcase demonstrating an inside-recess oatmeal Roman blind with muted lavender inset trim.',
      category: 'roman-blinds',
      roomType: 'Study Nook',
      fabricDetails: 'Textured cotton-linen weave with blackout cotton backing',
      colourDetails: 'Oatmeal Cream & Dusk Lavender',
      beforePhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Sample bare window nook concept',
          sortOrder: 0,
        ),
      ],
      afterPhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_roman_blinds.jpg',
          altText: 'Sample tailored inside-recess Roman blind',
          sortOrder: 0,
        ),
      ],
      galleryImages: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_roman_blinds.jpg',
          altText: 'Roman blind nook view',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Coordinated blind and curtain lounge',
          sortOrder: 1,
        ),
      ],
      displayOrder: 3,
      isSample: true,
    ),
    GalleryProject(
      id: 'proj-kitchen-pvc-blinds',
      slug: 'sample-kitchen-pvc-blinds',
      title: 'Bright Kitchen Moisture-Safe PVC Blinds',
      description:
          'Sample showcase of wipe-clean 25mm PVC Venetian blinds installed over a sunny kitchen sink counter.',
      category: 'pvc-blinds',
      roomType: 'Kitchen',
      fabricDetails: 'Extruded UV-stabilized moisture-proof 25mm PVC slats',
      colourDetails: 'Chalk White & Soft Sky Mist',
      beforePhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_wooden_blinds.jpg',
          altText: 'Sample sunlit window comparison',
          sortOrder: 0,
        ),
      ],
      afterPhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_pvc_blinds.jpg',
          altText: 'Sample installed kitchen PVC blinds',
          sortOrder: 0,
        ),
      ],
      galleryImages: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_pvc_blinds.jpg',
          altText: 'Kitchen PVC Venetian blind installation',
          sortOrder: 0,
        ),
      ],
      displayOrder: 4,
      isSample: true,
    ),
    GalleryProject(
      id: 'proj-dining-wooden-blinds',
      slug: 'sample-dining-wooden-blinds',
      title: 'Afternoon Light Architectural Wooden Blinds',
      description:
          'Sample showcase highlighting 50mm kiln-dried light-oak slats filtering warm afternoon sun in a dining space.',
      category: 'wooden-blinds',
      roomType: 'Dining Room',
      fabricDetails: '50mm satin-lacquered basswood timber slats',
      colourDetails: 'Warm Honey Oak',
      beforePhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_pvc_blinds.jpg',
          altText: 'Sample bright daylight glare baseline',
          sortOrder: 0,
        ),
      ],
      afterPhotos: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_wooden_blinds.jpg',
          altText: 'Sample finished honey oak wooden blinds',
          sortOrder: 0,
        ),
      ],
      galleryImages: <CatalogImage>[
        CatalogImage(
          url: 'assets/images/cat_wooden_blinds.jpg',
          altText: 'Dining room wooden blinds',
          sortOrder: 0,
        ),
        CatalogImage(
          url: 'assets/images/inspiration_lounge.jpg',
          altText: 'Timber & drapery pairing',
          sortOrder: 1,
        ),
      ],
      displayOrder: 5,
      isSample: true,
    ),
  ];
}
