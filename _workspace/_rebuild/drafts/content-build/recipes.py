# Recipes. line: (ingredient, amount, unit, optional)  step: (title, instruction, [ingredient ids], scene, timerSeconds or None)
# Ingredients that belong to a swap cluster are named by their role in the instruction text, never by their own name:
# greens (spinach, kale), herb (basil, parsley, cilantro), citrus (lemon, lime), cheese (cheddar, mozzarella),
# beans (chickpeas, black beans), milk or cream.
T = "g"
RECIPES = []
def R(id, title, base, minutes, lines, steps, tip=None):
    RECIPES.append(dict(id=id, title=title, base=base, minutes=minutes, lines=lines, steps=steps))

R("tomato-pasta", "Tomato Pasta", 3, 25,
  [("pasta","300","g",0),("tomato","400","g",0),("olive-oil","30","ml",0),("garlic","2","cloves",0),("salt","5","g",0),("black-pepper","1","g",1),("basil","10","g",1)],
  [("Prep the tomatoes and garlic","Chop the tomatoes. Slice the garlic thinly. If you have the herb, tear it.",["tomato","garlic","basil"],"prep",None),
   ("Boil the pasta","Bring a large pot of water to a boil and add the salt. Cook the pasta for 8 to 10 minutes, or as long as the package says.",["pasta","salt"],"pot",540),
   ("Warm the oil and garlic","Warm the oil in a wide pan over medium heat. Add the garlic and cook it for 1 minute, until it smells sweet. Do not let it brown.",["olive-oil","garlic"],"pan",None),
   ("Simmer the tomatoes","Add the tomatoes. Simmer them over medium heat until they break down into a sauce.",["tomato"],"pan",480),
   ("Toss together","Scoop out some of the pasta water, then drain the pasta. Toss the pasta in the sauce. Add a splash of the water until the sauce coats it.",["pasta"],"pan",None),
   ("Season and serve","Taste, then add the pepper. Top with the herb and serve right away.",["black-pepper","basil"],"plate",None)])

R("chicken-stir-fry", "Chicken Stir-fry", 2, 35,
  [("chicken-breast","300","g",0),("bell-pepper","2","pcs",0),("broccoli","150","g",0),("garlic","2","cloves",0),("ginger","10","g",0),("soy-sauce","30","ml",0),("olive-oil","15","ml",0),("rice","150","g",0),("cilantro","5","g",1),("chili-flakes","1","g",1)],
  [("Start the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",900),
   ("Prep everything","Slice the chicken into thin strips. Cut the peppers and the broccoli into bite-size pieces. Grate the ginger and mince the garlic.",["chicken-breast","bell-pepper","broccoli","ginger","garlic"],"prep",None),
   ("Sear the chicken","Heat the oil in a wok or a wide pan until it shimmers. Stir-fry the chicken until it is golden. It is done when no pink is left and a thermometer in the thickest piece reads 165°F (74°C).",["olive-oil","chicken-breast"],"pan",360),
   ("Add the vegetables","Add the peppers, the broccoli, the ginger and the garlic. Toss over high heat until the vegetables are just tender.",["bell-pepper","broccoli","ginger","garlic"],"pan",240),
   ("Glaze and serve","Pour in the soy sauce and toss to coat. Serve over the rice, with the herb and the chili flakes on top.",["soy-sauce","rice","cilantro","chili-flakes"],"plate",None)])

R("lentil-soup", "Lentil Soup", 4, 45,
  [("lentils","200","g",0),("onion","1","pcs",0),("carrot","2","pcs",0),("celery","2","pcs",0),("garlic","2","cloves",0),("vegetable-broth","1000","ml",0),("olive-oil","15","ml",0),("cumin","2","g",0),("salt","2","g",0),("parsley","5","g",1)],
  [("Prep the vegetables","Chop the onion, the carrots and the celery. Mince the garlic. Rinse the lentils and pick out any small stones.",["onion","carrot","celery","garlic","lentils"],"prep",None),
   ("Soften the vegetables","Warm the oil in a large pot over medium heat. Cook the onion, the carrots and the celery until they are soft.",["olive-oil","onion","carrot","celery"],"pot",300),
   ("Add lentils and broth","Stir in the garlic and the cumin for 30 seconds. Add the lentils and the broth, and bring to a boil.",["garlic","cumin","lentils","vegetable-broth"],"pot",None),
   ("Simmer","Lower the heat and simmer, partly covered, until the lentils are completely tender.",["lentils"],"pot",1500),
   ("Season and serve","Add the salt. For a thicker soup, blend about half of it. Serve with the herb on top.",["salt","parsley"],"plate",None)])

R("vegetable-curry", "Vegetable Curry", 3, 40,
  [("coconut-milk","400","ml",0),("curry-paste","40","g",0),("chickpeas","240","g",0),("spinach","100","g",0),("onion","1","pcs",0),("garlic","2","cloves",0),("ginger","10","g",0),("rice","200","g",0),("olive-oil","15","ml",0),("cilantro","5","g",1)],
  [("Start the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",900),
   ("Build the base","Chop the onion. Soften it in the oil over medium heat. Add the garlic, the ginger and the curry paste, and fry for 1 minute until fragrant.",["onion","olive-oil","garlic","ginger","curry-paste"],"pan",360),
   ("Simmer","Pour in the coconut milk and add the beans. Simmer until the sauce thickens a little.",["coconut-milk","chickpeas"],"pot",720),
   ("Wilt the greens","Stir in the greens until they wilt.",["spinach"],"pot",None),
   ("Serve","Spoon the curry over the rice and scatter the herb on top.",["rice","cilantro"],"plate",None)])

R("spinach-egg-skillet", "Spinach & Egg Skillet", 2, 20,
  [("spinach","150","g",0),("egg","4","pcs",0),("tomato","150","g",0),("garlic","1","cloves",0),("olive-oil","10","ml",0),("salt","1","g",0),("black-pepper","1","g",1),("feta","40","g",1),("chili-flakes","1","g",1)],
  [("Blister the tomatoes","Halve the tomatoes and slice the garlic. Warm the oil in a skillet, add both, and cook until the tomatoes soften.",["olive-oil","tomato","garlic"],"pan",180),
   ("Wilt the greens","Add the greens by the handful. Let each handful wilt before you add more.",["spinach"],"pan",None),
   ("Add the eggs","Make small wells in the greens and crack an egg into each. Add the salt and the pepper.",["egg","salt","black-pepper"],"pan",None),
   ("Cover and cook","Cover the skillet and cook on low until the whites and the yolks are firm. Eggs that are not firm can carry Salmonella.",["egg"],"pan",360),
   ("Finish","Crumble the feta over the top, add the chili flakes, and serve from the skillet.",["feta","chili-flakes"],"plate",None)])

R("chickpea-salad", "Chickpea Salad", 2, 10,
  [("chickpeas","240","g",0),("tomato","200","g",0),("onion","0.5","pcs",0),("lemon","1","pcs",0),("olive-oil","20","ml",0),("salt","1","g",0),("feta","60","g",1),("parsley","10","g",1)],
  [("Prep","Drain and rinse the beans. Chop the tomatoes. Slice the onion very thinly.",["chickpeas","tomato","onion"],"prep",None),
   ("Make the dressing","Whisk the juice of the citrus with the oil and the salt. Let the onion sit in it for 5 minutes to soften its bite.",["lemon","olive-oil","salt","onion"],"prep",300),
   ("Toss and serve","Toss the beans and the tomatoes with the dressing. Top with the feta and the herb.",["chickpeas","tomato","feta","parsley"],"plate",None)])

R("mushroom-risotto", "Mushroom Risotto", 3, 45,
  [("rice","240","g",0),("mushroom","300","g",0),("onion","1","pcs",0),("garlic","2","cloves",0),("vegetable-broth","900","ml",0),("butter","30","g",0),("salt","1","g",0),("cream","60","ml",1),("parsley","5","g",1)],
  [("Warm the broth","Heat the broth in a small pot and keep it just below a simmer.",["vegetable-broth"],"pot",None),
   ("Brown the mushrooms","Slice the mushrooms. Melt half of the butter in a wide pan and fry the mushrooms until golden. Set them aside.",["mushroom","butter"],"pan",360),
   ("Toast the rice","Chop the onion and the garlic. Soften them in the rest of the butter. Stir in the rice for 1 minute.",["onion","garlic","butter","rice"],"pan",None),
   ("Add the broth slowly","Add the warm broth a ladle at a time. Stir until each ladle is absorbed before you add the next. Short-grain rice gives the creamiest result.",["vegetable-broth","rice"],"pan",1080),
   ("Finish","Fold in the mushrooms, the milk or cream and the salt. Rest for 2 minutes, then scatter the herb on top.",["mushroom","cream","salt","parsley"],"plate",120)])

R("fried-rice", "Egg Fried Rice", 2, 30,
  [("rice","150","g",0),("egg","3","pcs",0),("peas","100","g",0),("carrot","1","pcs",0),("garlic","2","cloves",0),("soy-sauce","30","ml",0),("olive-oil","15","ml",0),("chili-flakes","1","g",1)],
  [("Cook the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",720),
   ("Cool the rice fast","Spread the hot rice on a tray so it cools quickly. Fry it within the hour, or put it in the refrigerator within 1 hour of cooking and fry it the next day. Cooked rice that has sat out for more than 2 hours should be thrown away.",["rice"],"prep",None),
   ("Scramble the eggs","Heat half of the oil in a wok. Scramble the eggs until they are firm, then set them aside.",["olive-oil","egg"],"pan",None),
   ("Fry the vegetables","Dice the carrot and mince the garlic. Stir-fry them with the peas in the rest of the oil for 2 minutes.",["carrot","garlic","peas","olive-oil"],"pan",120),
   ("Add the rice","Add the cold rice and fry until it is steaming hot all the way through. Rice kept in the refrigerator should reach 165°F (74°C).",["rice"],"pan",180),
   ("Season and serve","Return the eggs, add the soy sauce and toss. Finish with the chili flakes.",["egg","soy-sauce","chili-flakes"],"plate",None)])

R("beef-tacos", "Beef Tacos", 3, 25,
  [("tortilla","6","pcs",0),("ground-beef","400","g",0),("onion","1","pcs",0),("garlic","2","cloves",0),("tomato","150","g",0),("cumin","3","g",0),("salt","2","g",0),("avocado","1","pcs",1),("cilantro","5","g",1),("lime","1","pcs",1)],
  [("Prep the toppings","Dice the tomatoes and the avocado. Cut the citrus into wedges. Chop the onion and mince the garlic.",["tomato","avocado","lime","onion","garlic"],"prep",None),
   ("Brown the beef","Cook the beef with the onion and the garlic in a pan, breaking it up. It is done when no pink is left and a thermometer reads 160°F (71°C).",["ground-beef","onion","garlic"],"pan",480),
   ("Season","Stir in the cumin and the salt, and cook for 1 more minute.",["cumin","salt"],"pan",60),
   ("Warm the tortillas","Warm the tortillas in a dry pan, a few seconds on each side.",["tortilla"],"pan",None),
   ("Assemble","Fill the tortillas with the beef and the toppings. Finish with the herb.",["tortilla","ground-beef","tomato","avocado","lime","cilantro"],"plate",None)])

R("omelette", "Cheese Omelette", 1, 10,
  [("egg","3","pcs",0),("cheddar","40","g",0),("butter","10","g",0),("milk","20","ml",0),("salt","1","g",0),("black-pepper","1","g",1),("parsley","3","g",1)],
  [("Whisk","Whisk the eggs with the milk or cream, the salt and the pepper until no streaks are left.",["egg","milk","salt","black-pepper"],"prep",None),
   ("Cook","Melt the butter in a non-stick pan over medium-low heat. Pour in the eggs and stir gently until they begin to set. Stop stirring when no liquid egg is left on top.",["butter","egg"],"pan",120),
   ("Fill and fold","Scatter the cheese over one half. Fold the omelette in half and slide it onto a plate. Top with the herb.",["cheddar","parsley"],"plate",None)])

R("banana-oat-pancakes", "Banana Oat Pancakes", 2, 25,
  [("banana","2","pcs",0),("oats","100","g",0),("egg","2","pcs",0),("milk","120","ml",0),("butter","15","g",0),("honey","20","g",1)],
  [("Blend the batter","Blend the bananas, the oats, the eggs and the milk or cream until smooth. Let the batter rest for 5 minutes.",["banana","oats","egg","milk"],"prep",300),
   ("Heat the pan","Melt a little of the butter in a pan over medium heat.",["butter"],"pan",None),
   ("Cook the pancakes","Pour small rounds of batter. Cook for 2 minutes, flip, and cook for 2 more minutes, until golden and set in the middle. Add more butter as needed.",["butter"],"pan",240),
   ("Serve","Stack the pancakes and drizzle with the honey.",["honey"],"plate",None)])

R("minestrone", "Minestrone", 4, 50,
  [("pasta","100","g",0),("zucchini","1","pcs",0),("carrot","2","pcs",0),("celery","2","pcs",0),("onion","1","pcs",0),("garlic","2","cloves",0),("tomato","400","g",0),("black-beans","240","g",0),("vegetable-broth","1200","ml",0),("olive-oil","20","ml",0),("salt","2","g",0),("spinach","50","g",1),("basil","5","g",1)],
  [("Prep the vegetables","Chop the onion, the carrots, the celery, the zucchini and the tomatoes. Mince the garlic. Drain and rinse the beans.",["onion","carrot","celery","zucchini","tomato","garlic","black-beans"],"prep",None),
   ("Soften the vegetables","Warm the oil in a large pot. Cook the onion, the carrots, the celery and the garlic until soft.",["olive-oil","onion","carrot","celery","garlic"],"pot",480),
   ("Simmer","Add the tomatoes, the zucchini, the beans and the broth. Bring to a boil, then simmer.",["tomato","zucchini","black-beans","vegetable-broth"],"pot",900),
   ("Add the pasta","Stir in the pasta and cook until it is tender, following the package.",["pasta"],"pot",600),
   ("Finish","Stir in the greens until they wilt. Add the salt. Serve with the herb on top.",["spinach","salt","basil"],"plate",None)])

R("lemon-salmon", "Lemon Garlic Salmon", 2, 30,
  [("salmon","300","g",0),("lemon","1","pcs",0),("garlic","2","cloves",0),("butter","20","g",0),("rice","150","g",0),("broccoli","200","g",0),("salt","1","g",0),("parsley","5","g",1)],
  [("Start the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",900),
   ("Heat the oven","Heat the oven to 400°F (200°C). Cut the broccoli into florets and mince the garlic.",["broccoli","garlic"],"prep",None),
   ("Prepare the tray","Put the salmon and the broccoli on a tray. Dot with the butter, the garlic and the salt.",["salmon","broccoli","butter","garlic","salt"],"oven",None),
   ("Roast","Squeeze half of the citrus over the tray and roast. The salmon is done when a thermometer reads 145°F (63°C), or when the flesh turns opaque and flakes easily with a fork.",["lemon","salmon"],"oven",720),
   ("Serve","Serve the salmon and the broccoli over the rice, with the rest of the citrus and the herb.",["rice","lemon","parsley"],"plate",None)])

R("shakshuka", "Shakshuka", 3, 40,
  [("egg","5","pcs",0),("tomato","600","g",0),("bell-pepper","1","pcs",0),("onion","1","pcs",0),("garlic","3","cloves",0),("olive-oil","20","ml",0),("cumin","3","g",0),("salt","2","g",0),("feta","50","g",1),("cilantro","5","g",1),("bread","4","pcs",1)],
  [("Prep the vegetables","Slice the onion and the pepper. Mince the garlic. Chop the tomatoes.",["onion","bell-pepper","garlic","tomato"],"prep",None),
   ("Soften the vegetables","Warm the oil in a deep skillet. Cook the onion and the pepper until soft.",["olive-oil","onion","bell-pepper"],"pan",480),
   ("Make the sauce","Add the garlic, the cumin, the salt and the tomatoes. Simmer until the sauce is thick.",["garlic","cumin","salt","tomato"],"pan",600),
   ("Poach the eggs","Make wells in the sauce and crack an egg into each. Cover and cook until the whites and the yolks are firm.",["egg"],"pan",480),
   ("Serve","Top with the feta and the herb. Serve with the bread.",["feta","cilantro","bread"],"plate",None)])

R("garlic-shrimp-pasta", "Garlic Shrimp Pasta", 2, 25,
  [("pasta","200","g",0),("shrimp","250","g",0),("garlic","4","cloves",0),("butter","30","g",0),("lemon","1","pcs",0),("salt","3","g",0),("chili-flakes","1","g",1),("parsley","5","g",1)],
  [("Boil the pasta","Bring a large pot of water to a boil and add the salt. Cook the pasta until it is al dente, following the package.",["pasta","salt"],"pot",540),
   ("Prep","Slice the garlic. Pat the shrimp dry.",["garlic","shrimp"],"prep",None),
   ("Cook the shrimp","Melt the butter in a wide pan. Add the garlic and the shrimp. Cook for 2 to 3 minutes on each side, until the shrimp are pink and opaque.",["butter","garlic","shrimp"],"pan",300),
   ("Toss and serve","Drain the pasta and toss it in the pan with the juice of the citrus. Top with the chili flakes and the herb.",["pasta","lemon","chili-flakes","parsley"],"plate",None)])

R("potato-frittata", "Potato Frittata", 4, 45,
  [("potato","400","g",0),("egg","6","pcs",0),("onion","1","pcs",0),("olive-oil","30","ml",0),("salt","2","g",0),("cheddar","50","g",1)],
  [("Prep","Slice the potatoes thinly. Slice the onion.",["potato","onion"],"prep",None),
   ("Cook the potatoes","Cook the potatoes and the onion gently in the oil in an oven-safe pan until the potatoes are tender.",["potato","onion","olive-oil"],"pan",900),
   ("Add the eggs","Beat the eggs with the salt and pour them over the potatoes. Scatter the cheese on top.",["egg","salt","cheddar"],"pan",None),
   ("Set the edges","Cook on low until the edges are set.",["egg"],"pan",300),
   ("Finish under the broiler","Move the pan under a hot broiler until the top is golden and the middle is firm. A thermometer in the middle should read 160°F (71°C).",["egg"],"oven",300)])

R("bean-quesadillas", "Bean Quesadillas", 2, 20,
  [("tortilla","4","pcs",0),("black-beans","240","g",0),("cheddar","120","g",0),("bell-pepper","1","pcs",0),("butter","10","g",0),("cumin","2","g",0),("avocado","1","pcs",1),("lime","1","pcs",1),("cilantro","3","g",1)],
  [("Make the filling","Drain and rinse the beans. Mash them with the cumin. Dice the pepper finely.",["black-beans","cumin","bell-pepper"],"prep",None),
   ("Fill","Spread the beans over half of each tortilla. Add the pepper and the cheese, then fold each tortilla in half.",["tortilla","black-beans","bell-pepper","cheddar"],"prep",None),
   ("Crisp","Melt a little butter in a pan. Cook the quesadillas until golden on both sides and the cheese has melted.",["butter"],"pan",300),
   ("Serve","Cut into wedges. Serve with the avocado, the citrus and the herb.",["avocado","lime","cilantro"],"plate",None)])

R("broccoli-cheddar-soup", "Broccoli Cheddar Soup", 4, 40,
  [("broccoli","400","g",0),("cheddar","150","g",0),("onion","1","pcs",0),("carrot","1","pcs",0),("butter","30","g",0),("flour","30","g",0),("milk","500","ml",0),("vegetable-broth","500","ml",0),("bread","4","pcs",1)],
  [("Prep","Chop the onion and the broccoli. Grate the carrot and the cheese.",["onion","broccoli","carrot","cheddar"],"prep",None),
   ("Make the base","Melt the butter in a pot and soften the onion in it. Stir in the flour and cook for 1 minute.",["butter","onion","flour"],"pot",300),
   ("Add the liquids","Slowly whisk in the milk or cream and the broth. Add the broccoli and the carrot. Simmer until the broccoli is tender.",["milk","vegetable-broth","broccoli","carrot"],"pot",900),
   ("Blend","Blend part of the soup, leaving some pieces. When you blend hot soup, fill the blender no more than halfway and hold the lid down with a towel.",["broccoli"],"pot",None),
   ("Melt the cheese","Take the pot off the heat. Stir in the cheese until it melts. Serve with the bread.",["cheddar","bread"],"plate",None)])

R("yogurt-parfait", "Yogurt Parfait", 2, 5,
  [("yogurt","300","g",0),("oats","60","g",0),("apple","1","pcs",0),("honey","20","g",0),("banana","1","pcs",1)],
  [("Prep the fruit","Dice the apple. Slice the banana if you have one.",["apple","banana"],"prep",None),
   ("Layer","Layer the yogurt, the oats and the fruit in glasses. Finish with the honey.",["yogurt","oats","apple","banana","honey"],"plate",None)])

R("caprese-toast", "Caprese Toast", 2, 10,
  [("bread","4","pcs",0),("mozzarella","125","g",0),("tomato","200","g",0),("olive-oil","15","ml",0),("salt","1","g",0),("black-pepper","1","g",1),("basil","5","g",1)],
  [("Toast the bread","Toast the bread until it is golden.",["bread"],"pan",180),
   ("Top","Slice the cheese and the tomatoes. Layer them on the toast.",["mozzarella","tomato","bread"],"prep",None),
   ("Finish","Drizzle with the oil. Add the salt and the pepper, and top with the herb.",["olive-oil","salt","black-pepper","basil"],"plate",None)])

R("tofu-stir-fry", "Crispy Tofu Stir-fry", 2, 35,
  [("tofu","350","g",0),("broccoli","200","g",0),("bell-pepper","1","pcs",0),("soy-sauce","40","ml",0),("ginger","10","g",0),("garlic","2","cloves",0),("honey","15","g",0),("olive-oil","20","ml",0),("rice","150","g",0),("chili-flakes","1","g",1)],
  [("Start the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",900),
   ("Prep","Press the tofu between paper towels to dry it, then cut it into cubes. Cut the broccoli and the pepper. Grate the ginger and mince the garlic.",["tofu","broccoli","bell-pepper","ginger","garlic"],"prep",None),
   ("Crisp the tofu","Heat the oil in a wide pan. Fry the tofu until it is crisp on all sides.",["olive-oil","tofu"],"pan",480),
   ("Cook the vegetables","Add the broccoli, the pepper, the garlic and the ginger. Stir-fry until just tender.",["broccoli","bell-pepper","garlic","ginger"],"pan",240),
   ("Glaze and serve","Add the soy sauce and the honey. Toss until sticky. Serve over the rice with the chili flakes.",["soy-sauce","honey","rice","chili-flakes"],"plate",None)])

R("kale-chickpea-soup", "Kale & Chickpea Soup", 4, 40,
  [("kale","150","g",0),("chickpeas","480","g",0),("onion","1","pcs",0),("carrot","2","pcs",0),("garlic","3","cloves",0),("vegetable-broth","1000","ml",0),("olive-oil","20","ml",0),("salt","2","g",0),("lemon","1","pcs",1),("bread","4","pcs",1)],
  [("Prep","Chop the onion and the carrots. Mince the garlic. Tear the greens off their stems. Drain and rinse the beans.",["onion","carrot","garlic","kale","chickpeas"],"prep",None),
   ("Soften the vegetables","Warm the oil in a pot. Cook the onion, the carrots and the garlic until soft.",["olive-oil","onion","carrot","garlic"],"pot",360),
   ("Simmer","Add the beans and the broth. Simmer gently.",["chickpeas","vegetable-broth"],"pot",900),
   ("Add the greens","Stir in the greens and cook until tender. Add the salt. Mash a few beans against the side of the pot to thicken the broth.",["kale","salt"],"pot",240),
   ("Serve","Finish with a squeeze of the citrus. Serve with the bread.",["lemon","bread"],"plate",None)])

R("creamy-mushroom-pasta", "Creamy Mushroom Pasta", 2, 30,
  [("pasta","200","g",0),("mushroom","250","g",0),("cream","150","ml",0),("garlic","2","cloves",0),("butter","20","g",0),("salt","3","g",0),("black-pepper","1","g",1),("parsley","5","g",1)],
  [("Boil the pasta","Bring a large pot of water to a boil and add the salt. Cook the pasta until it is al dente, following the package.",["pasta","salt"],"pot",540),
   ("Brown the mushrooms","Slice the mushrooms and the garlic. Melt the butter in a wide pan and fry the mushrooms until golden.",["mushroom","garlic","butter"],"pan",420),
   ("Make the sauce","Add the garlic and cook for 1 minute. Pour in the milk or cream and simmer until it thickens a little.",["garlic","cream"],"pan",240),
   ("Toss and serve","Drain the pasta and toss it in the sauce. Add the pepper and the herb.",["pasta","black-pepper","parsley"],"plate",None)])

R("chicken-fajitas", "Chicken Fajitas", 3, 30,
  [("chicken-breast","400","g",0),("bell-pepper","2","pcs",0),("onion","1","pcs",0),("tortilla","6","pcs",0),("olive-oil","20","ml",0),("cumin","3","g",0),("salt","2","g",0),("lime","1","pcs",1),("cilantro","5","g",1),("avocado","1","pcs",1)],
  [("Prep","Slice the chicken into thin strips. Slice the peppers and the onion. Toss the chicken with the cumin and the salt.",["chicken-breast","bell-pepper","onion","cumin","salt"],"prep",None),
   ("Cook the chicken","Heat half of the oil in a large pan over high heat. Cook the chicken until it is golden. It is done when no pink is left and a thermometer in the thickest piece reads 165°F (74°C). Set it aside.",["olive-oil","chicken-breast"],"pan",420),
   ("Cook the vegetables","Add the rest of the oil. Cook the peppers and the onion until they are soft and a little charred.",["olive-oil","bell-pepper","onion"],"pan",300),
   ("Warm the tortillas","Warm the tortillas in a dry pan, a few seconds on each side.",["tortilla"],"pan",None),
   ("Assemble","Fill the tortillas with the chicken and the vegetables. Serve with the citrus, the herb and the avocado.",["tortilla","chicken-breast","bell-pepper","onion","lime","cilantro","avocado"],"plate",None)])

R("black-bean-rice-bowl", "Black Bean Rice Bowl", 2, 30,
  [("rice","150","g",0),("black-beans","240","g",0),("tomato","150","g",0),("avocado","1","pcs",0),("olive-oil","10","ml",0),("cumin","2","g",0),("salt","1","g",0),("lime","1","pcs",1),("cilantro","5","g",1)],
  [("Cook the rice","Rinse the rice. Put it in a pot with about twice its volume of water, cover it, and simmer on low until the water is gone.",["rice"],"pot",900),
   ("Warm the beans","Drain and rinse the beans. Warm them in the oil with the cumin and the salt until they are steaming hot.",["black-beans","olive-oil","cumin","salt"],"pan",300),
   ("Prep the toppings","Dice the tomatoes and the avocado. Cut the citrus into wedges.",["tomato","avocado","lime"],"prep",None),
   ("Build the bowls","Put the rice in bowls. Add the beans, the tomatoes and the avocado. Squeeze the citrus over the top and add the herb.",["rice","black-beans","tomato","avocado","lime","cilantro"],"plate",None)])

R("tomato-soup", "Tomato Soup", 4, 45,
  [("tomato","800","g",0),("onion","1","pcs",0),("garlic","2","cloves",0),("vegetable-broth","500","ml",0),("olive-oil","20","ml",0),("salt","2","g",0),("black-pepper","1","g",1),("cream","60","ml",1),("basil","5","g",1)],
  [("Prep","Chop the tomatoes and the onion. Mince the garlic.",["tomato","onion","garlic"],"prep",None),
   ("Soften the onion","Warm the oil in a pot. Cook the onion until soft. Add the garlic for 1 minute.",["olive-oil","onion","garlic"],"pot",300),
   ("Simmer","Add the tomatoes, the broth and the salt. Bring to a boil, then simmer until the tomatoes are very soft.",["tomato","vegetable-broth","salt"],"pot",1500),
   ("Blend","Blend the soup until smooth. When you blend hot soup, fill the blender no more than halfway and hold the lid down with a towel.",["tomato"],"pot",None),
   ("Serve","Stir in the milk or cream if you like. Add the pepper. Serve with the herb on top.",["cream","black-pepper","basil"],"plate",None)])

R("zucchini-fritters", "Zucchini Fritters", 3, 35,
  [("zucchini","2","pcs",0),("egg","2","pcs",0),("flour","60","g",0),("olive-oil","30","ml",0),("salt","2","g",0),("black-pepper","1","g",1),("feta","80","g",1),("parsley","5","g",1)],
  [("Grate and salt","Grate the zucchini. Toss it with half of the salt and let it sit for 10 minutes.",["zucchini","salt"],"prep",600),
   ("Squeeze","Squeeze the zucchini in a clean towel to remove as much water as you can.",["zucchini"],"prep",None),
   ("Mix the batter","Mix the zucchini with the eggs, the flour, the rest of the salt and the pepper. Crumble in the feta and add the herb.",["zucchini","egg","flour","salt","black-pepper","feta","parsley"],"prep",None),
   ("Fry","Warm the oil in a wide pan over medium heat. Drop spoonfuls of the batter and flatten them. Cook for 3 minutes on each side, until golden and firm in the middle.",["olive-oil"],"pan",360),
   ("Serve","Serve the fritters warm.",[],"plate",None)])

R("roasted-vegetables", "Roasted Vegetables", 3, 50,
  [("potato","500","g",0),("carrot","3","pcs",0),("zucchini","1","pcs",0),("onion","1","pcs",0),("olive-oil","40","ml",0),("salt","3","g",0),("black-pepper","1","g",1),("parsley","5","g",1)],
  [("Heat the oven","Heat the oven to 425°F (220°C).",[],"oven",None),
   ("Cut the vegetables","Cut the potatoes and the carrots into pieces about the same size. Cut the zucchini and the onion into larger pieces, because they cook faster.",["potato","carrot","zucchini","onion"],"prep",None),
   ("Season","Toss the vegetables on a tray with the oil, the salt and the pepper. Spread them in one layer.",["potato","carrot","zucchini","onion","olive-oil","salt","black-pepper"],"prep",None),
   ("Roast","Roast the tray, turning the vegetables once halfway, until the potatoes are tender and golden at the edges.",["potato","carrot","zucchini","onion"],"oven",2400),
   ("Serve","Scatter the herb on top and serve hot.",["parsley"],"plate",None)])

R("apple-oat-crisp", "Apple Oat Crisp", 4, 55,
  [("apple","4","pcs",0),("oats","80","g",0),("butter","50","g",0),("sugar","40","g",0),("flour","30","g",0),("salt","1","g",1)],
  [("Heat the oven","Heat the oven to 350°F (180°C).",[],"oven",None),
   ("Prep the apples","Core the apples and slice them thin. Spread them in a baking dish.",["apple"],"prep",None),
   ("Make the topping","Rub the butter into the oats, the sugar, the flour and the salt with your fingertips until it looks like coarse crumbs.",["butter","oats","sugar","flour","salt"],"prep",None),
   ("Bake","Spread the topping over the apples. Bake until the top is golden and the apples are soft.",["apple"],"oven",2100),
   ("Rest","Let the crisp rest for 10 minutes before serving. It will be very hot inside.",[],"plate",600)])

R("orange-carrot-salad", "Orange Carrot Salad", 2, 15,
  [("carrot","3","pcs",0),("orange","2","pcs",0),("olive-oil","20","ml",0),("vinegar","15","ml",0),("salt","1","g",0),("black-pepper","1","g",1),("parsley","5","g",1)],
  [("Grate the carrots","Peel and grate the carrots.",["carrot"],"prep",None),
   ("Prep the oranges","Peel the oranges, removing the white pith. Cut them into segments and keep the juice.",["orange"],"prep",None),
   ("Make the dressing","Whisk the oil, the vinegar, the salt and a splash of the orange juice.",["olive-oil","vinegar","salt","orange"],"prep",None),
   ("Toss and serve","Toss the carrots and the orange segments with the dressing. Add the pepper and the herb.",["carrot","orange","black-pepper","parsley"],"plate",None)])
