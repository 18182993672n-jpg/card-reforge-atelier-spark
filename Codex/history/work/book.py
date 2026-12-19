import json,pathlib
src=json.loads(pathlib.Path("./game/data/affixes.json").read_text("utf-8"))
ids="""forest_arson ignite breaking_bad envenom ice_ice_ice steam electric_shock electric_spark blizzard rolling_thunder good_luck bounce_back bull_market_quant revenge adult_choice second_life king_of_qin broaden_horizons demanding_client tech_bro handsome_designer investment_banker heavenly_music watermelon_ambush student_council_officer mentor salt_in_the_wound boiling_frog perpetual_motion repay_evil_with_kindness carve_the_boat throw_the_fight fail_exam bear_market_retailer retake_course blind_date short_holiday come_here insult_the_designer market_correction weak_kidneys all_in hundred_days_to_exam nicotine legendary_gaming fundraising capybara""".split()
for i in src['affixes']:
 i['active']=i['category']=='stat' or i['id'] in ids
 for k in ['implemented','phase','value_score']:i.pop(k,None)
print(sum(x['active'] for x in src['affixes']))
pathlib.Path('outputs/Ember/data/book.json').write_text(json.dumps(src,ensure_ascii=False,indent=1),'utf8')
