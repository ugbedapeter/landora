/// Remote placeholder photography (Unsplash) used until listings are served
/// from Supabase Storage. Sized via query params to keep payloads small.
abstract final class AppImages {
  static String unsplash(String id, {int width = 900}) =>
      'https://images.unsplash.com/photo-$id?auto=format&fit=crop&w=$width&q=75';

  // Hero & marketing
  static final hero = unsplash('1613490493576-7fde63acd811', width: 2000);
  static final heroMobile = unsplash('1613490493576-7fde63acd811', width: 1000);
  static final auth = unsplash('1600596542815-ffad4c1539a9', width: 1400);
  static final ctaKeys = unsplash('1560518883-ce09059eeffa', width: 1200);

  // Onboarding
  static final onboardingDiscover = unsplash(
    '1580587771525-78b9dba3b914',
    width: 1200,
  );
  static final onboardingAgents = unsplash(
    '1600210492486-724fe5c67fb0',
    width: 1200,
  );
  static final onboardingMove = unsplash(
    '1616594039964-ae9021a400a0',
    width: 1200,
  );

  // Exteriors
  static final villaPool = unsplash('1600596542815-ffad4c1539a9');
  static final modernTwilight = unsplash('1600585154340-be6161a56a0c');
  static final whiteVilla = unsplash('1512917774080-9991f1c4c750');
  static final glassVilla = unsplash('1613490493576-7fde63acd811');
  static final terraceHouse = unsplash('1580587771525-78b9dba3b914');
  static final contemporaryHome = unsplash('1600566753190-17f0baa2a6c3');
  static final resortPool = unsplash('1542314831-068cd1dbfeeb');
  static final poolsideMansion = unsplash('1564013799919-ab600027ffc6');

  // Interiors
  static final livingBright = unsplash('1502672260266-1c1ef2d93688');
  static final livingApartment = unsplash('1522708323590-d24dbb6b0267');
  static final livingOpenPlan = unsplash('1560448204-e02f11c3d0e2');
  static final livingMinimal = unsplash('1493809842364-78817add7ffb');
  static final livingModern = unsplash('1600607687939-ce8a6c25118c');
  static final livingStyled = unsplash('1600210492486-724fe5c67fb0');
  static final bedroomLuxe = unsplash('1616594039964-ae9021a400a0');
  static final loungeWarm = unsplash('1618221195710-dd6b41faaea6');
  static final kitchen = unsplash('1507089947368-19c1da9775ae');
  static final bedroomBright = unsplash('1595526114035-0d45ed16cfbf');

  // Commercial & land
  static final officeTowers = unsplash('1486406146926-c627a92ad1ab');
  static final officeInterior = unsplash('1497366216548-37526070297c');
  static final land = unsplash('1500382017468-9049fed747ef');
  static final warehouse = unsplash('1586528116311-ad8dd3c8310d');
  static final shopfront = unsplash('1441986300917-64674bd600d8');

  // Agent portraits
  static final agentAmaka = unsplash('1531123897727-8f129e1688ce', width: 300);
  static final agentTunde = unsplash('1506277886164-e25aa3f4ef7f', width: 300);
  static final agentChidi = unsplash('1522529599102-193c0d76b5b6', width: 300);
  static final agentFolake = unsplash('1611432579699-484f7990b127', width: 300);
  static final agentEmeka = unsplash('1531384441138-2736e62e0919', width: 300);
}
