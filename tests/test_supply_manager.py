import collections, json
import sys
from pathlib import Path
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import supply_manager
from supply_manager import (
    RECIPES, recipe_cost, production_costs, full_conset_cost,
    ecto_equivalent, armbrace_equivalent,
    automatic_replenishment_due,
    choose_full_conset_component, may_buy_more_materials,
    material_batches, normalize_config,
)


class SupplyPricingTests(unittest.TestCase):
    def setUp(self):
        self.prices = {
            "bones": 100, "plant_fibers": 200, "dust": 300,
            "feathers": 400, "iron": 500,
        }

    def test_recipes_round_materials_up_to_whole_ten_item_trader_batches(self):
        scroll = recipe_cost("Res Scrolls", self.prices)
        self.assertEqual(scroll["materials"]["bones"]["batches"], 3)
        self.assertEqual(scroll["materials"]["plant_fibers"]["purchased_quantity"], 30)
        self.assertEqual(scroll["total"], 3 * 100 + 3 * 200 + 250)

    def test_essence_recipe_and_fee(self):
        result = recipe_cost("Essence of Celerity", self.prices)
        self.assertEqual(result["total"], 5 * 300 + 5 * 400 + 250)
        self.assertEqual(result["trader"], "Kwat")

    def test_grail_and_armor_materials(self):
        costs = production_costs({"material_prices_per_10": self.prices})
        self.assertEqual(set(RECIPES["Grail of Might"]["materials"]), {"dust", "iron"})
        self.assertEqual(set(RECIPES["Armor of Salvation"]["materials"]), {"bones", "iron"})
        self.assertEqual(costs["Grail of Might"]["total"], 5 * 300 + 5 * 500 + 250)
        self.assertEqual(costs["Armor of Salvation"]["total"], 5 * 100 + 5 * 500 + 250)

    def test_full_conset_is_essence_grail_and_armor_not_scrolls(self):
        config = {"material_prices_per_10": self.prices}
        expected = sum(production_costs(config)[item]["total"] for item in (
            "Essence of Celerity", "Grail of Might", "Armor of Salvation"
        ))
        self.assertEqual(full_conset_cost(config), expected)

    def test_ecto_and_arm_equivalents(self):
        self.assertEqual(ecto_equivalent(14000, 7000), 2)
        self.assertEqual(armbrace_equivalent(14000, 7000, 35), 2 / 35)
        self.assertIsNone(ecto_equivalent(100, 0))

    def test_bank_threshold(self):
        self.assertFalse(automatic_replenishment_due(799999, 800000))
        self.assertTrue(automatic_replenishment_due(800000, 800000))

    def test_full_conset_balances_lowest_stock_component(self):
        stock = {"Essence of Celerity": 20, "Grail of Might": 15, "Armor of Salvation": 10}
        self.assertEqual(choose_full_conset_component(stock), "Armor of Salvation")

    def test_keep_one_inventory_slot_free(self):
        self.assertTrue(may_buy_more_materials(2, 1))
        self.assertFalse(may_buy_more_materials(1, 1))

    def test_batch_validation(self):
        self.assertEqual(material_batches(25), 3)
        with self.assertRaises(ValueError):
            material_batches(-1)

    def test_config_normalization_preserves_new_defaults(self):
        config = normalize_config({"bank_gold_threshold": "800000", "automatic_profile": "invalid", "manual_profile": "Res Scrolls"})
        self.assertEqual(config["bank_gold_threshold"], 800000)
        self.assertEqual(config["automatic_profile"], "Res Scrolls")
        self.assertNotIn("manual_profile", config)
        self.assertEqual(config["ectos_per_armbrace"], 35.0)

class Inventory(unittest.TestCase):
    """Snapshots written by the bot -> totals, mod texts and searches of the Inventory tab."""
    DEMON='091598270200A8200A0848210810B8A7000000C0'
    @staticmethod
    def line(model,kind,quantity=1,code='',name='',bag=1,slot=1,rarity=2621,flags=1,extra=0,custom=0,equipped=0):
        return '\t'.join(map(str,(bag,slot,model,kind,rarity,quantity,extra,flags,custom,equipped,code,name)))
    @staticmethod
    def snapshot(who,updated,*lines):
        return '#inv\t1\t'+who+'\t'+updated+'\t100\r\n'+''.join(l+'\r\n' for l in lines)
    def inventory(self):
        cake=lambda n,slot=1:self.line(22269,9,n,name='Birthday Cupcake',flags=0x80001,slot=slot)
        shield=self.line(780,24,code=self.DEMON,name='Echovald Shield',rarity=2624)
        files={'inv_Main One__Main One.tsv':self.snapshot('Main One','2026-12-23 10:00:00',cake(250),cake(20,2),shield),
               'inv_Main One__Mule Two.tsv':self.snapshot('Mule Two','2026-12-22 10:00:00',cake(5)),
               'inv_Main One___storage.tsv':self.snapshot('@storage','2026-12-22 09:00:00',cake(999)),
               'inv_Mule Two___storage.tsv':self.snapshot('@storage','2026-12-23 10:00:00',cake(100)),
               'inv_Main One___roster.tsv':'#roster\t1\t2026-12-23 10:00:00\r\nMain One\r\nMule Two\r\nBank Three\r\n',
               'inv_Other__Other.tsv':self.snapshot('Other','2026-12-23 10:00:00',cake(7)),
               'inv_Stranger__Stranger.tsv':self.snapshot('Stranger','2026-12-23 10:00:00',cake(1000))}
        return supply_manager.build_inventory(files,{'Main One':['Main One','Mule Two'],'Other':['Other']})
    def test_mods_read_like_the_game(self):
        decoded=supply_manager.decode_mods(self.DEMON)
        self.assertEqual(decoded['mods'],['Received physical damage -2 (while in a Stance)','Armor +10 (vs. Demons)'])
        self.assertEqual((decoded['stat'],decoded['requirement']),('Armor 16',(9,'Tactics')))
        self.assertIn('Reduces Blind duration on you by 20%',supply_manager.decode_mods('DF017824')['mods'])
        self.assertEqual(supply_manager.decode_mods('650108240A327822')['mods'],['Inscription "Strength and Honor"','Damage +10% (while Health is above 50%)'])
        for broken in ('','0','zz','0A08482',None):self.assertEqual(supply_manager.decode_mods(broken)['mods'],[])
    def test_storage_counts_once_and_stacks_add_up(self):
        inventory=self.inventory();groups=supply_manager.inventory_groups(inventory,'cupcakes')
        self.assertEqual([(g['account'],g['quantity']) for g in groups],[('Main One',375),('Other',7)])
        self.assertEqual(groups[0]['places'],[('Main One',270),('Mule Two',5),('@storage',100)])
        self.assertEqual(inventory['Main One']['roster'],['Main One','Mule Two','Bank Three'])
    def test_search_by_mod_name_and_requirement(self):
        inventory=self.inventory()
        found=lambda query,scope='all':[g['item']['name'] for g in supply_manager.inventory_groups(inventory,query,scope,'Main One')]
        for query in ('Demon','demons','+10 demon','shield tactics 9','r9 demon','gold shield','vs. Demons'):self.assertEqual(found(query),['Echovald Shield'],query)
        self.assertEqual(found('Demon','mods'),['Echovald Shield']);self.assertEqual(found('Demon','names'),[])
        for query in ('+1 demon','r8 demon','charr'):self.assertEqual(found(query),[],query)
    def test_gold_value_is_kept_but_not_shown(self):
        shield=self.line(780,24,code=self.DEMON,name='Echovald Shield',rarity=2624)
        for line,value in ((shield+'\t\t284',284),(shield+'\t',None),(shield,None)):  # new bot, bot before 2.15.0, oldest
            files={'inv_Main One__Main One.tsv':self.snapshot('Main One','2026-12-23 10:00:00',line)}
            group,=supply_manager.inventory_groups(supply_manager.build_inventory(files,{'Main One':['Main One']}))
            self.assertEqual(group['value'],value);self.assertNotIn('284',' '.join(group['item']['details'])+group['item']['search']['all'])
    def test_of_the_profession_sets_a_rank(self):
        ranks={'06':'Soul Reaping','11':'Strength','10':'Divine Favor','17':'Expertise','00':'Fast Casting','0C':'Energy Storage',
               '23':'Critical Strikes','24':'Spawning Power','28':'Leadership','2C':'Mysticism'}
        for code,name in ranks.items():
            self.assertEqual(supply_manager.decode_mods('05'+code+'A828')['mods'],[name+': 5 (if your rank is lower. No effect in PvP.)'])
        # The end of a real Peacock's Wrath of the Elementalist, and an axe with a lower roll.
        self.assertIn('Energy Storage: 5 (if your rank is lower. No effect in PvP.)',supply_manager.decode_mods('0A0298270006B8242A02082455043025050CA828000098260B16A8A7000000C0')['mods'])
        self.assertEqual(supply_manager.short_mod(supply_manager.decode_mods('0406A828')['mods'][0]),'soul reaping 4')

    def test_a_mod_that_two_parts_add_is_listed_twice(self):
        code='091498270002B8240F0038220100E820EB000824D701302513141824AA00082454013025000328255401302501'+'00E8200F16A8A7000000C0'
        row=self.line(1,27,code=code,name='Vampiric Katana of Swordsmanship',rarity=2624)+'\t\t296'
        item=supply_manager.inventory_groups(supply_manager.build_inventory({'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',row)},{'A':['A']}))[0]['item']
        self.assertEqual([''.join(text for text,_ in line) for line in supply_manager.tooltip_lines(item,296)],  # as in the game
            ['Vampiric Katana of Swordsmanship','Slashing Dmg: 15-22 (Requires 9 Swordsmanship)','Damage +15%','Health regeneration -1',
             'Swordsmanship +1 (19% chance while using skills)','Life Draining: 3','Health regeneration -1','Value: 296 gold'])
        self.assertEqual(supply_manager.decode_mods('0002B824'*2)['mods'],['Slashing Damage'])

    def test_sell_post_is_sorted_coded_and_short(self):
        files={'inv_Main One__Main One.tsv':self.snapshot('Main One','2026-12-23 10:00:00',
            self.line(780,24,code=self.DEMON,name='Echovald Shield',rarity=2624)+'\t\t284',
            self.line(781,24,code=self.DEMON,name='Bladed Shield',rarity=2624),self.line(782,24,code=self.DEMON,name='Bronze Shield',rarity=2624),
            self.line(22269,9,250,code=self.DEMON,name='Birthday Cupcake',flags=0x80001))}
        groups=supply_manager.inventory_groups(supply_manager.build_inventory(files,{'Main One':['Main One']}))
        post=supply_manager.sell_post([(g['item'],g['quantity'],g['value']) for g in reversed(groups+groups[:1])])  # the cupcakes of two accounts
        self.assertEqual(groups[0]['item']['name'],'Birthday Cupcake');self.assertEqual([line for *_,line in post],['B1: Birthday Cupcake x500','B2: Bladed Shield q9 tac -2 ws, +10 vs demons',
            'B3: Bronze Shield q9 tac -2 ws, +10 vs demons','E1: Echovald Shield q9 tac -2 ws, +10 vs demons'])
        tip=[''.join(text for text,_ in line) for line in supply_manager.tooltip_lines(post[3][1],post[3][2])]
        self.assertEqual(tip,['Echovald Shield','Armor: 16 (Requires 9 Tactics)','Received physical damage -2 (while in a Stance)','Armor +10 (vs. Demons)','Value: 284 gold'])
        self.assertEqual(len(supply_manager.tooltip_lines(post[0][1])),1)
        short=supply_manager.short_mod
        for text,expected in (('Healing Prayers +1 (20% chance while using skills)','+1 healing (20%)'),('Tactics +1 (20% chance while using skills)','+1 tac (20%)'),
            ('Received physical damage -5 (Chance: 20%)','-5 (20%)'),('Health +45 (while Enchanted)','+45 we'),('Health +30','+30 hp'),
            ('Damage +15% (while Health is above 50%)','+15% ^50'),('Energy +5','+5e'),('Holy Damage','Holy Damage')):self.assertEqual(short(text),expected)
    def test_damage_type_belongs_to_the_damage_line(self):
        code=lambda identifier,x,y:bytes((x,y,(identifier<<4)&255,identifier>>4)).hex().upper()
        weapon=code(0x279,9,20)+code(0x27A,22,15);slashing,cold=[supply_manager.MOD_DAMAGE.index(k) if isinstance(supply_manager.MOD_DAMAGE,(tuple,list)) else next(i for i,n in supply_manager.MOD_DAMAGE.items() if n==k) for k in ('Slashing','Cold')]
        def item(*kinds):
            row=self.line(1,27,code=weapon+''.join(code(0x24B,0,k) for k in kinds),name='Long Sword',rarity=2624)
            return supply_manager.inventory_groups(supply_manager.build_inventory({'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',row)},{'A':['A']}))[0]['item']
        attribute=supply_manager.item_stats(item())['requirement'][1]
        for kinds,line,text in (((slashing,),'Slashing Dmg: 22-15',''),((slashing,cold),'Cold Dmg: 22-15',' cold dmg')):
            tip=supply_manager.tooltip_lines(item(*kinds));self.assertEqual((len(tip),tip[1][0][0]),(2,line))
            self.assertEqual(supply_manager.post_line('L1',item(*kinds)),'L1: Long Sword q9 '+attribute+text)
    def test_staff_shows_base_energy_and_deathbane_names_undead(self):
        code='000AC0A2'+'0B16A027'+'AF017000'+'00008000'+'00134022';row=self.line(1,26,code=code,name='Smiting Staff of Deathbane',rarity=2624)
        item=supply_manager.inventory_groups(supply_manager.build_inventory({'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',row)},{'A':['A']}))[0]['item']
        tip=[''.join(text for text,_ in line) for line in supply_manager.tooltip_lines(item)]
        self.assertEqual(tip[1:],['Damage: 11-22','Energy +10','Damage +19% (vs. Undead)'])
    def test_items_customized_for_their_holder_are_left_out(self):
        worn=lambda owner,name:self.line(1,4,code='',name=name,custom=1)+'\t'+owner
        files={'inv_Cinco__Cinco.tsv':self.snapshot('Cinco','2026-12-23 10:00:00',worn('Cinco',"Tenderfoot's Shoes"),worn('Taco','Taco Axe'),worn('','Old Boots')),
               'inv_Cinco___storage.tsv':self.snapshot('@storage','2026-12-23 10:00:00',worn('Taco','Taco Bow'),worn('Cinco','Cinco Bow'))}
        groups=supply_manager.inventory_groups(supply_manager.build_inventory(files,{'Cinco':['Cinco']}))
        self.assertEqual({g['item']['name']:g['item']['blocked'] for g in groups},{'Taco Axe':'Customized for Taco','Old Boots':'Customized',
            'Taco Bow':'Customized for Taco','Cinco Bow':'Customized for Cinco'})
    def test_categories_but_ectoplasm_stays_on_its_own(self):
        rows=[self.line(948,11,name='Iron Ingot'),self.line(930,11,name='Glob of Ectoplasm'),self.line(21803,9,name='Dervish Tome'),
              self.line(21789,9,name='Elite Elementalist Tome'),self.line(22269,9,name='Birthday Cupcake'),self.line(21131,30,name='Torment Gemstone')]
        items={g['item']['name']:g['item'] for g in supply_manager.inventory_groups(supply_manager.build_inventory({'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',*rows)},{'A':['A']}))}
        self.assertEqual({n:i['category'] for n,i in items.items()},{'Iron Ingot':'Materials','Glob of Ectoplasm':'','Dervish Tome':'Tomes','Elite Elementalist Tome':'Tomes','Birthday Cupcake':'Consumables','Torment Gemstone':'DoA Gems'})
        self.assertEqual(items['Dervish Tome']['details'],['Regular skills, Dervish']);self.assertEqual(items['Elite Elementalist Tome']['details'],['Elite skills, Elementalist'])
    def test_base_name_drops_only_upgrades_the_item_has(self):
        upgrade=lambda *ids:''.join(bytes((i&255,i>>8,0x08,0x24)).hex() for i in ids)
        for name,ids,base in (('Celestial Compass of Aptitude',(0x217,0x1C0),'Celestial Compass'),('Celestial Compass of Fortitude',(0x218,),'Celestial Compass'),
                ('Zealous Zodiac Longbow',(0xA5,0x15C),'Zodiac Longbow'),('Barbed Zodiac Longbow of Defense',(0x147,0xC6),'Zodiac Longbow'),('Celestial Compass',(),'Celestial Compass'),
                ('Vampiric Talon Daggers of the Ranger',(0x133,0x228),'Talon Daggers'),('Crippling Bramble Blade of Swordsmanship',(0xEB,0x95),'Bramble Blade'),
                ('Fan of Purity of Memory',(0x15F,),'Fan of Purity'),('Hale Dragon Staff of Ogreslaying',(0x9D,0xD7),'Dragon Staff'),
                ('Icy Dragon Sword of Enchanting',(0xE2,),'Icy Dragon Sword'),('Fiery Dragon Sword of the Assassin',(0x22E,0x90),'Fiery Dragon Sword'),
                ('Scepter of the Forgotten',(0x16A,),'Scepter of the Forgotten'),('Aegis of Terror',(),'Aegis of Terror'),('Scythe of Corruption',(0x16F,0x18B),'Scythe of Corruption')):
            self.assertEqual(supply_manager.base_item_name(name,upgrade(*ids)),base)
    def layout(self,accounts,**more):
        """accounts: {account: {who: (slots, [(name, stacks or quantity list)])}}"""
        kinds={'Cupcake':(22269,9),'Corn':(28431,9),'Kabob':(17060,9),'Soup':(17061,9),'Essence':(24859,9),'Tome':(21796,9),'Kit':(5899,29),'Dust':(929,11),'Shield':(780,24),'Grip':(900,8)}
        inventory={}
        for account,places in accounts.items():
            result=inventory[account]={'places':{},'roster':[]}
            for who,(slots,items) in places.items():
                rows=[]
                for name,amounts in items:
                    model,kind=kinds[name];stack=kind in (9,11)
                    for q in ([250]*amounts if stack else [1]*amounts) if isinstance(amounts,int) else amounts:
                        rows.append([8 if who=='@storage' else 1,len(rows)+1,model,kind,2621,q,0,0x80001 if stack else 1,0,0,'' if stack else '%08d'%len(rows),name,''])
                result['places'][who]={'who':who,'updated':'','gold':0,'rows':rows,'slots':slots,'pack':getattr(self,'packs',{}).get((account,who),0)}
        plan=supply_manager.plan_layout(inventory,{'A':'MainA','B':'MainB'},**more)
        self.check_layout(inventory,plan);return plan,lambda a,w:{plan['themes'][t]['label']:s for t,(s,q) in (plan['chests'] if w=='@storage' else plan['characters'])[(a,w)]['themes'].items()}
    def check_layout(self,inventory,plan):
        """Nothing is lost or doubled, the moves give exactly the layout, and no character is overfilled."""
        now={}
        for a,d in inventory.items():
            for w,p in d['places'].items():
                for r in p['rows']:key=(supply_manager.kind_key(supply_manager.describe_item(r)),a,w);now[key]=now.get(key,0)+r[5]
        for e in plan['deletions']:now[(e['kind'],*e['where'])]-=e['quantity']
        self.assertTrue(all(sum(q for (k,_,_),q in now.items() if k==key)>=total for key,total in plan['totals'].items()))
        fixed=dict(now)
        for m in plan['moves']:
            self.assertEqual(m['trade'],m['from'][0]!=m['to'][0])
            now[(m['kind'],*m['from'])]-=m['quantity'];now[(m['kind'],*m['to'])]=now.get((m['kind'],*m['to']),0)+m['quantity'];self.assertGreaterEqual(now[(m['kind'],*m['from'])],0)
        for places in (plan['characters'],plan['chests']):
            for where,c in places.items():
                if c['used']:self.assertLessEqual(c['after'],c['slots']);self.assertLessEqual(c['pack_after'],max(c['pack'],c['pack_before']))
                for key,quantity in c['items'].items():self.assertEqual(now[(key,*where)],quantity)
        for key,total in plan['totals'].items():
            self.assertEqual(sum(c['items'].get(key,0) for places in (plan['characters'],plan['chests']) for c in places.values()),total)
    def test_layout_fills_characters_with_what_they_mostly_hold(self):
        plan,at=self.layout({
            'A':{'MainA':(20,[('Tome',2),('Kit',1),('Essence',1)]),'Cake':(20,[('Cupcake',12),('Corn',5)]),'Food':(20,[('Kabob',9),('Soup',8)]),'@storage':(50,[('Cupcake',3),('Dust',4)])},
            'B':{'MainB':(20,[('Corn',1)]),'Gear':(20,[('Shield',15),('Corn',3)]),'Corn':(20,[('Corn',11),('Cupcake',9)]),'@storage':(50,[('Shield',2),('Grip',2)])}},crafters={'A'})
        self.assertEqual(at('A','Cake'),{'Cupcake':20});self.assertEqual(at('B','Corn'),{'Corn':20})
        self.assertEqual(at('B','Gear')['Weapons'],17);self.assertEqual(at('B','Gear')['Runes and upgrades'],2)  # similar items fill the gaps
        self.assertEqual({k:v for k,v in at('A','Food').items() if k in ('Kabob','Soup')},{'Kabob':9,'Soup':8})
        for account,main in (('A','MainA'),('B','MainB')):self.assertFalse(at(account,main))
        self.assertEqual(plan['characters'][('A','MainA')]['after'],2);self.assertEqual(plan['chests'][('A','@storage')]['fixed'],4)  # kit and conset; dust of a crafter
        self.assertTrue(all(c['after']==c['slots'] for c in plan['characters'].values() if c['used']))
        self.assertTrue(any(m['trade'] for m in plan['moves']))
    def test_assigned_storage_goes_first_and_in_order(self):
        sm=supply_manager
        accounts={'A':{'MainA':(20,[('Tome',2)]),'One':(20,[('Corn',20)]),'Two':(20,[('Tome',6),('Shield',5)]),'@storage':(100,[('Soup',2)])},
                  'B':{'MainB':(20,[]),'Three':(20,[('Shield',9),('Cupcake',7)]),'Four':(20,[('Kabob',10)]),'@storage':(100,[('Tome',3)])}}
        storage=lambda *entries:{'storage':[list(e) for e in entries]}
        plan,at=self.layout(accounts,options=storage(('A','One',['Tomes','item:Cupcake'])))
        self.assertEqual({k:at('A','One')[k] for k in ('Tomes','Cupcake')},{'Tomes':11,'Cupcake':7});self.assertEqual(sum(at('A','One').values()),20)  # corn made room, some of it fills what is left
        self.assertEqual(plan['assigned'],{('A','One'):[('Tomes',11),('item:Cupcake',7)]});self.assertFalse(plan['short'])
        # More than fits: the order decides, and what is left over is reported and stored as usual.
        plan,at=self.layout(accounts,options=storage(('A','One',['type:Shield','Tomes'])))
        self.assertEqual(at('A','One'),{'Weapons':14,'Tomes':6});self.assertEqual(plan['short'],{'Tomes':5})
        plan,at=self.layout(accounts,options=storage(('A','One',['Tomes','type:Shield'])))
        self.assertEqual(at('A','One'),{'Tomes':11,'Weapons':9});self.assertEqual(plan['short'],{'type:Shield':5})
        # A first choice beats somebody else's second choice; the exact item beats the group.
        plan,at=self.layout(accounts,options=storage(('A','One',['Tomes','type:Shield']),('B','Four',['type:Shield'])))
        self.assertEqual((at('A','One')['Tomes'],at('B','Four')['Weapons']),(11,14));self.assertNotIn('Weapons',at('A','One'))
        plan,at=self.layout(accounts,options=storage(('A','One',['type:Shield']),('B','Four',['item:Shield'])));self.assertEqual(plan['assigned'][('B','Four')],[('item:Shield',14)])
        # A main character becomes storage as well, but can still trade; ignoring somebody switches the assignment off.
        plan,at=self.layout(accounts,options=storage(('B','MainB',['Tomes','item:Corn'])))
        self.assertEqual(at('B','MainB'),{'Tomes':11,'Corn':2});self.assertEqual(plan['characters'][('B','MainB')]['after'],13)
        plan,at=self.layout(accounts,options={**storage(('A','One',['Tomes'])),'use':[['A','One',False]]});self.assertFalse(plan['assigned']);self.assertNotIn('Tomes',at('A','One'))
        self.assertTrue(sm.valid_plan_options({'storage':[['A','One',['Tomes']]],'custom':['item:Bone']}))
        for bad in ({'storage':[['A','One']]},{'storage':[['A','One','Tomes']]},{'storage':[['A',1,['x']]]},{'storage':{}},{'custom':[1]},{'custom':'x'}):self.assertFalse(sm.valid_plan_options(bad))
        # Equipment packs of the assigned character take its weapons first.
        self.packs={('A','One'):5};plan,at=self.layout(accounts,options=storage(('A','One',['type:Shield','Tomes'])))
        self.assertEqual((at('A','One')['Weapons'],at('A','One')['Tomes'],plan['short']),(14,11,{}));del self.packs
    def test_the_list_of_assignable_items(self):
        row=lambda model,kind,name,flags=0x80001:[1,1,model,kind,2621,1,0,flags,0,0,'',name,'']
        inventory={'A':{'places':{'One':{'rows':[row(22269,9,'Birthday Cupcake'),row(22269,9,'Birthday Cupcake'),row(24859,9,'Essence of Celerity'),row(21796,9,'Warrior Tome'),row(921,11,'Bone'),row(500,24,'Echovald Shield',1)]}}}}
        choices=supply_manager.storage_choices(inventory,['item:Bone','item:Echovald Shield','item:Birthday Cupcake']);labels={c[1]:c[2:] for c in choices}
        self.assertEqual([c[1] for c in choices[:8]],['Armor of Salvation','Birthday Cupcake','Essence of Celerity','Grail of Might','Scroll of Resurrection','Tomes','DoA Gems','Mini Rift Warden']);self.assertEqual((labels['Essence of Celerity'],labels['Grail of Might']),((1,False),(0,False)))
        self.assertEqual((labels['Birthday Cupcake'],labels['Shields'],labels['Staffs'],labels['Bone'],labels['Echovald Shield']),((2,False),(1,False),(0,False),(1,True),(1,True)))
    def test_crafted_supplies_move_only_when_assigned(self):
        sm=supply_manager;row=lambda bag,slot,model,name,n=250:[bag,slot,model,9,2621,n,0,0x80001,0,0,'',name,''];place=lambda rows,slots=20:{'rows':rows,'slots':slots,'pack':0}
        scrolls=lambda bag,*amounts:[row(bag,i+1,26501,'Scroll of Resurrection',n) for i,n in enumerate(amounts)]
        inventory={'A':{'places':{'Main':place(scrolls(1,30)),'One':place([]),'@storage':place(scrolls(8,250,250,112)+[row(8,20,36985,'Ministerial Commendation'),row(8,21,24859,'Essence of Celerity')],100)}},
                   'B':{'places':{'MainB':place([]),'Scrolls':place([]),'@storage':place(scrolls(8,106),100)}}}
        mains={'A':'Main','B':'MainB'};options={'storage':[['B','Scrolls',['item:Scroll of Resurrection']]]};key='26501-0-'
        for crafters in ((),('A','B')):
            self.assertFalse(sm.plan_layout(inventory,mains,{},(),crafters)['moves']);self.assertFalse(sm.open_space_goal(inventory,mains,{},(),crafters,every=True)['moves'])
            plan=sm.plan_layout(inventory,mains,options,(),crafters);self.assertEqual(plan['characters'][('B','Scrolls')]['items'],{key:748});self.assertEqual(set(plan['totals']),{key})  # nothing else of the bots' own
            for goal in (sm.layout_goal(inventory,plan,mains,(),crafters),sm.open_space_goal(inventory,mains,options,(),crafters,every=True)['goal']):
                state=sm.LayoutState(inventory,json.loads(json.dumps(goal)))
                for _ in range(12):
                    if not sm.next_layout_jobs(state):break
                self.assertEqual((state.missing(),state.has(('B','Scrolls'),key)),(0,748))
        self.assertFalse(sm.plan_layout(inventory,mains,{'storage':[['B','Scrolls',['item:Ministerial Commendation']]]})['moves'])
    def test_organize_follows_assigned_storage(self):
        sm=supply_manager;row=lambda bag,slot,model,name:[bag,slot,model,9,2621,250,0,0x80001,0,0,'',name,'']
        place=lambda rows,slots=20:{'rows':rows,'slots':slots,'pack':0};corn=lambda bag,n:[row(bag,i+1,28431,'Corn') for i in range(n)]
        inventory={'A':{'places':{'Main':place([]),'Corny':place(corn(1,6)),'Other':place([]),'@storage':place(corn(8,3)+[row(8,9,22269,'Cupcake')],100)}},'B':{'places':{'MainB':place([]),'@storage':place([],100)}}}
        mains={'A':'Main','B':'MainB'};go=lambda options:{(m[0].split('-')[0],m[2]) for m in sm.open_space_goal(inventory,mains,options,every=True)['moves']}
        self.assertEqual({t for k,t in go({}) if k=='28431'},{('A','Corny')})
        self.assertEqual({t for k,t in go({'storage':[['A','Other',['item:Corn']]]}) if k=='28431'},{('A','Other')})
        self.assertEqual({t for k,t in go({'storage':[['B','MainB',['item:Cupcake']]]}) if k=='22269'},{('B','MainB')})
    def test_layout_homes_packs_and_deletions(self):
        accounts={'A':{'MainA':(20,[]),'Gear':(20,[('Shield',6),('Grip',3)]),'Cake':(20,[('Cupcake',20)]),'@storage':(50,[('Soup',2)])},
                  'B':{'MainB':(20,[('Soup',1)]),'Gear2':(20,[('Shield',18)]),'Corn':(20,[('Corn',20)]),'@storage':(50,[('Grip',2)])}}
        soup='17061-0-'
        plan,at=self.layout(accounts,options={'homes':{'Weapons':'A','Upgrades':'A'},'delete':[soup]})
        self.assertEqual(at('A','Gear'),{'Weapons':15,'Runes and upgrades':5});self.assertEqual(at('A','Cake'),{'Cupcake':20})
        self.assertEqual(sum(e['quantity'] for e in plan['deletions']),750);self.assertEqual({e['where'] for e in plan['deletions']},{('A','@storage'),('B','MainB')});self.assertNotIn(soup,plan['totals'])
        self.packs={('B','Corn'):10,('A','Cake'):5}
        plan,at=self.layout(accounts,options={'homes':{'Weapons':'A','Upgrades':'A'}})
        self.assertEqual(at('A','Cake'),{'Cupcake':20,'Weapons':5});self.assertEqual(plan['characters'][('A','Cake')]['after'],20);self.assertEqual(plan['characters'][('A','Cake')]['pack_after'],5)
        self.assertEqual(at('B','Corn'),{'Corn':20,'Weapons':4});self.assertNotIn('Weapons',at('B','Gear2'))
        self.assertEqual([supply_manager.pack_slots(x) for x in ({'rows':[]},{'rows':[[5,12]]},{'rows':[[5,12]],'pack':20})],[0,15,20])
        self.assertTrue(supply_manager.valid_plan_options({'homes':{'a':'b'},'delete':['x']}))
        for bad in ({'homes':{'a':1}},{'delete':[1]},{'delete':'x'}):self.assertFalse(supply_manager.valid_plan_options(bad))
    def play(self,inventory,jobs):
        """A bot that carries job lines out slot by slot, knowing nothing of how they were planned."""
        weapon=lambda r:r[3]==24
        def matches(r,i):return (r[2],r[6],r[10])==(i['model'],i['extra'],i['code']) and not r[8]
        def free(place,chest,r):
            used={(x[0],x[1]) for x in place['rows']}
            if not chest and weapon(r):
                for n in range(1,(place['pack'] or 0)+1):
                    if (5,n) not in used:return 5,n
            for n in range(1,place['slots']+1):
                if (8 if chest else 1,n) not in used:return 8 if chest else 1,n
            self.fail('no free slot')
        def move(source,target,to_chest,i):
            left=i['quantity']
            while left:
                rows=sorted((r for r in source['rows'] if matches(r,i)),key=lambda r:(r[5],r[0]==5));self.assertTrue(rows,'not all of it was there');r=rows[0];n=min(left,r[5])
                partial=next((t for t in target['rows'] if matches(t,i) and r[7]&0x80000 and t[5]<250),None)
                if partial:n=min(n,250-partial[5]);partial[5]+=n
                else:bag,slot=free(target,to_chest,r);target['rows'].append([bag,slot,*r[2:5],n,*r[6:]])
                r[5]-=n;left-=n
                if not r[5]:source['rows'].remove(r)
        for job in jobs:
            places=inventory[job['account']]['places'];chest=places['@storage']
            for i in job['items']:
                place=places[i['who']]
                if i['op']=='put':move(place,chest,True,i)
                elif i['op']=='take':move(chest,place,False,i)
                elif i['op']=='give':move(chest,inventory[job['to']]['places']['@storage'],True,i)
                elif i['op']=='pack':
                    for r in [r for r in place['rows'] if matches(r,i) and r[0]!=5][:i['quantity']]:
                        r[0],r[1]=free(place,False,r);self.assertEqual(r[0],5)
                elif i['op']=='merge':
                    rows=[r for r in place['rows'] if matches(r,i)];total=sum(r[5] for r in rows)
                    for r in rows:r[5]=min(250,total);total-=r[5]
                    place['rows']=[r for r in place['rows'] if r[5]]
    def test_several_items_in_one_request(self):
        parse=supply_manager.parse_requests;want=[(2,'cupcake'),(2,'egg'),(1,'warsup'),(1,'transmo')]
        for text in ('trade me 2 cupcake, 2 egg, 1 warsup (war supply), 1 transmo (transmorgifier tonics)','Trade me 2 cupcake,2 egg,1 warsup,1 transmo','trade 2 cupcake 2 egg 1 warsup 1 transmo',
                     'TRADE ME 2 cupcake, 2 egg, warsup and 1 transmo.'):self.assertEqual([(n,q.lower()) for n,q in parse(text)],want,text)
        for text,result in (('trade me 7 pie',[(7,'pie')]),('trade me 12 full stacks war supplies.',[(12,'war supplies')]),('trade me a stack of gitb & 3x corn',[(1,'gitb'),(3,'corn')]),('trade me',[]),('trade me ,',[]),('hello',[])):
            self.assertEqual(parse(text),result,text)
        names=['Birthday Cupcake','Golden Egg','Eggnog','War Supplies','Transmogrifier Tonic','Yuletide Tonic']
        self.assertEqual([supply_manager.named_items(q,names) for _,q in want],[['Birthday Cupcake'],['Golden Egg'],['War Supplies'],['Transmogrifier Tonic']])
        k=(1,0,'','X');bases={'a':'A','b':'B'};pick=lambda wanted:[(a,w,q) for a,w,_,q in supply_manager.pick_items(wanted,bases)]
        # The egg is only on b's mule: the pie comes from there too instead of stopping another bot.
        self.assertEqual(pick({'pie':({('a','A'):{k:5},('b','Mule'):{k:3}},2),'egg':({('b','Mule'):{k:2}},2)}),[('b','Mule',2),('b','Mule',2)])
        self.assertEqual(pick({'pie':({('a','M1'):{k:2}},2),'egg':({('a','M2'):{k:1},('b','M3'):{k:4}},3)}),[('a','M1',2),('b','M3',3)])  # several accounts when needed
        self.assertEqual(pick({'pie':({('a','M1'):{k:2},('b','M3'):{k:2}},4)}),[('a','M1',2),('b','M3',2)])

    def test_take_this_stuff_is_understood(self):
        for text in ('take this stuff','Take This Stuff','TAKE THESE','take that!','take my stuff','take everything'):self.assertTrue(supply_manager.TAKE_ALL.fullmatch(text),text)
        for text,name in (('take this stuff',''),('Take this Fifty','fifty'),('TAKE THIS STUFF, SPICY!','spicy'),('take these on account 3','3'),('take everything please','')):self.assertEqual(supply_manager.taker_name(text),name,text)
        for text in ('take','takes this','trade me 1 pie','please take this'):self.assertIsNone(supply_manager.TAKE_ALL.fullmatch(text),text)

    def test_full_chests_are_emptied_into_open_spaces(self):
        sm=supply_manager
        def row(bag,slot,model,quantity,name):return [bag,slot,model,9,2621,quantity,0,0x80000,0,0,'',name,'']
        def place(rows,slots):return {'rows':rows,'slots':slots,'pack':0}
        pie,corn=28436,28432
        def stock(chest_rows,mule,other=()):
            return {'A':{'places':{sm.INVENTORY_STORAGE:place(chest_rows,100),'Main':place([],45),'Mule':place(mule,45)}},
                    'B':{'places':{sm.INVENTORY_STORAGE:place([],100),'Boss':place([],45),'Bank':place(list(other),45)}}}
        chest=[row(8+i//25,i%25+1,pie if i<60 else corn,250,'Slice of Pumpkin Pie' if i<60 else 'Candy Corn') for i in range(95)]
        mule=[row(1+i//20 if i<20 else 3,i%20+1,corn,250,'Candy Corn') for i in range(35)]
        mains={'A':'Main','B':'Boss'};inventory=stock(chest,mule)
        found=sm.open_space_goal(inventory,mains,low=15)
        self.assertEqual(found['open'],{'A':(5,10),'B':(100,45)});self.assertEqual(found['slots'],10)
        moved=found['goal'];self.assertEqual({k:v//250 for k,v in moved['places']['A']['Mule'].items()},{next(iter(moved['places']['A']['Mule'])):45})  # corn goes to corn
        self.assertNotIn('Main',moved['places']['A']);self.assertNotIn('B',moved['places'])
        state=sm.LayoutState(inventory,moved);jobs=sm.next_layout_jobs(state)
        self.assertEqual([(l['who'],l['op'],l['quantity'],l['name']) for j in jobs for l in j['items']],[('Mule','take',2500,'Candy Corn')]);self.assertEqual(sm.next_layout_jobs(state),[]);self.assertEqual(state.missing(),0)
        self.assertEqual(sm.open_space_goal(stock(chest[:80],mule),mains,low=15)['slots'],0)  # not low
        self.assertEqual(sm.open_space_goal(stock(chest[:80],mule),mains,low=15,every=True)['slots'],10)
        # The own account is full: another account takes what is missing, by trade.
        full=mule+[row(4,i+1,corn,250,'Candy Corn') for i in range(10)];inventory=stock(chest,full);found=sm.open_space_goal(inventory,mains,low=15);self.assertEqual(found['slots'],10)
        state=sm.LayoutState(inventory,found['goal']);kinds=[]
        for _ in range(9):
            jobs=sm.next_layout_jobs(state)
            if not jobs:break
            kinds+=[j['kind'] for j in jobs]
        self.assertEqual(kinds,['trade','move']);self.assertEqual(state.missing(),0);self.assertEqual(state.places['A',sm.INVENTORY_STORAGE]['free'],15)
        self.assertEqual(sm.open_space_goal(inventory,mains,{'use':[['B','Bank',False]]},low=15)['slots'],10)  # then the roomy chest of B
        found=sm.open_space_goal(inventory,mains,{'use':[['B','Bank',False]]},low=15);self.assertEqual(list(found['goal']['places']['B']),[sm.INVENTORY_STORAGE])
        state=sm.LayoutState(inventory,found['goal']);self.assertEqual([j['kind'] for j in sm.next_layout_jobs(state)],['trade']);self.assertEqual((sm.next_layout_jobs(state),state.missing()),([],0))
        inventory['B']['places'][sm.INVENTORY_STORAGE]['rows']=chest[:76];self.assertEqual(sm.open_space_goal(inventory,mains,{'use':[['B','Bank',False]]},low=15)['slots'],0)  # not roomy

    def test_loose_items_go_to_the_character_that_collects_them(self):
        sm=supply_manager;pie,corn,egg=28436,28432,22752
        row=lambda bag,slot,model,n,name:(bag,slot,model,9,2624,n,0,0x20080001,0,0,'',name,'')
        place=lambda rows,slots=45:{'rows':rows,'slots':slots,'time':'2026-12-23 10:00:00','level':20,'gold':0}
        inventory={'A':{'places':{'Main':place([row(1,1,pie,7,'Pie')]),'New':place([]),sm.INVENTORY_STORAGE:place([row(8,1,corn,30,'Candy Corn'),row(8,2,egg,9,'Golden Egg')],100)},'roster':[]},
                   'B':{'places':{'Boss':place([]),'Pies':place([row(1,i+1,pie,250,'Pie') for i in range(20)]),'Corns':place([row(1,i+1,corn,250,'Candy Corn') for i in range(20)]),sm.INVENTORY_STORAGE:place([],100)},'roster':[]}}
        mains={'A':'Main','B':'Boss'};go=lambda options=None,every=True:[(f['goal']['kinds'][k]['name'],a[1],b[1],q) for f in [sm.open_space_goal(inventory,mains,options,every=every)] for k,a,b,q,_ in f['moves']]
        self.assertEqual(sorted(go()),[('Candy Corn','@storage','Corns',30),('Golden Egg','@storage','New',9),('Pie','Main','Pies',7)])  # a new character takes what has no home
        self.assertEqual(go(every=False),[])  # by itself: only when a chest is low
        self.assertEqual(sorted(go({'use':[['B','Pies',False],['A','New',False]]})),[('Candy Corn','@storage','Corns',30)])
        self.assertEqual({m[0] for m in go({'use':[['A','Main',False]]})},{'Candy Corn','Golden Egg'})  # an ignored main character keeps its own
        goal=sm.open_space_goal(inventory,mains,every=True)['goal'];state=sm.LayoutState(inventory,goal)
        for _ in range(9):
            if not sm.next_layout_jobs(state):break
        self.assertEqual(state.missing(),0);self.assertEqual(state.places['A','Main']['free'],45)

    def test_requests_are_understood_with_shorthand_names(self):
        parse=supply_manager.parse_request
        for text,want in (('Trade me 7 pie',(7,'pie')),('trade me 7 pie',(7,'pie')),('TRADE ME 7 PIE',(7,'PIE')),('trade me 3x  corn!',(3,'corn')),('Trade me 2 stacks of lunars',(2,'lunars')),('trade me a stack of gitb',(1,'gitb')),
                          ('Trade me pie',(1,'pie')),('trade me 12 full stacks war supplies.',(12,'war supplies')),('trade me',None),('trade 1 pie',(1,'pie')),('hello',None),('please trade me 7 pie',None)):
            self.assertEqual(parse(text),want,text)
        names=['Slice of Pumpkin Pie','Pumpkin Cookie','Candy Corn','Candy Apple','Hard Apple Cider','Golden Egg','Eggnog','Lunar Fortune','Ghost-in-the-Box','Birthday Cupcake','Delicious Cake',
               'Transmogrifier Tonic','Yuletide Tonic','War Supplies','Drake Kabob','Pahnai Salad','Witch\'s Brew','Tengu Support Flare']
        one=lambda query:supply_manager.named_items(query,names)
        for query,want in (('pie','Slice of Pumpkin Pie'),('Pies','Slice of Pumpkin Pie'),('corn','Candy Corn'),('CC','Candy Corn'),('Lunars','Lunar Fortune'),('GitB','Ghost-in-the-Box'),('gitbs','Ghost-in-the-Box'),
                           ('ghost in the box','Ghost-in-the-Box'),('apples','Candy Apple'),('cider','Hard Apple Cider'),('eggs','Golden Egg'),('eggnog','Eggnog'),('cupcakes','Birthday Cupcake'),('cake','Delicious Cake'),
                           ('transmog','Transmogrifier Tonic'),('war supplies','War Supplies'),('ws','War Supplies'),('DK','Drake Kabob'),('witches brew',None),('brew',"Witch's Brew"),('flares','Tengu Support Flare'),('res scrolls','Scroll of Resurrection')):
            self.assertEqual(one(query),[want] if want else [],query)
        names+=['Imperial Guard Lockbox','Imperial Guard Requisition Order','Imperial Guard Reinforcement Order','Seal of the Dragon Empire']
        for want,queries in (('Seal of the Dragon Empire',('seal','seals','Seals','dragon seals','seals of the dragon empire')),('Tengu Support Flare',('tengu','Tengus','tengu flares')),
                             ('Imperial Guard Reinforcement Order',('guard','guards','Imperial Guards','guard orders')),('Imperial Guard Lockbox',('lockbox',)),
                             ('Essence of Celerity',('essence','essences')),('Grail of Might',('grail','grails')),('Armor of Salvation',('armor','armors'))):
            for query in queries:self.assertEqual(one(query),[want],query)
        self.assertEqual(parse('trade me 20 seals'),(20,'seals'));self.assertEqual(supply_manager.parse_requests('trade me 20 seals, 1 guard and 2 tengu'),[(20,'seals'),(1,'guard'),(2,'tengu')])
        self.assertEqual([supply_manager.request_unit(n) for n in ('Seal of the Dragon Empire','Imperial Guard Reinforcement Order','Tengu Support Flare','Essence of Celerity','Grail of Might','Armor of Salvation','Jadeite Summoning Stone')],[250]*6+[1])
        self.assertEqual(one('pumpkin'),['Pumpkin Cookie','Slice of Pumpkin Pie']);self.assertEqual(one('candy'),['Candy Apple','Candy Corn']);self.assertEqual(one('xyz'),[]);self.assertEqual(one('!'),[])
    def test_requested_stacks_come_from_as_few_characters_as_possible(self):
        pie=('28436','pie');row=lambda n,slot,name='Slice of Pumpkin Pie',flags=0x80001:self.line(28436,9,n,name=name,flags=flags,slot=slot)
        files={'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',row(250,1),row(250,2),row(249,3),row(250,4,flags=0x80101)),
               'inv_A___storage.tsv':self.snapshot('@storage','2026-12-23 10:00:00',row(250,1)),
               'inv_A__Mule.tsv':self.snapshot('Mule','2026-12-23 10:00:00',*[row(250,n) for n in range(1,9)]),
               'inv_B__B.tsv':self.snapshot('B','2026-12-23 10:00:00',*[row(250,n) for n in range(1,6)])}
        inventory=supply_manager.build_inventory(files,{'a':['A','Mule'],'b':['B']});stock=supply_manager.request_stock(inventory)['Slice of Pumpkin Pie']
        count=lambda s:{w:sum(k.values()) for w,k in s.items()}
        self.assertEqual(count(stock),{('a','A'):2,('a','@storage'):1,('a','Mule'):8,('b','B'):5})
        bases={'a':'A','b':'B'};pick=lambda n:[(a,w,q) for a,w,_,q in supply_manager.pick_stacks(stock,n,bases)]
        self.assertEqual(pick(1),[('a','@storage',1)]);self.assertEqual(pick(2),[('a','A',2)]);self.assertEqual(pick(4),[('b','B',4)]);self.assertEqual(pick(7),[('a','Mule',7)])
        self.assertEqual(sum(q for *_,q in pick(16)),16);self.assertEqual({a for a,*_ in pick(16)},{'a','b'})
        for n in range(1,17):
            rows=pick(n);self.assertEqual(sum(q for *_,q in rows),n);self.assertTrue(all(q<=count(stock)[a,w] for a,w,q in rows));self.assertEqual(len({r[:2] for r in rows}),len(rows))
        kind=next(iter(stock['b','B']));left=supply_manager.request_stock(inventory,reserved={('b','B',*kind[:3]):300})['Slice of Pumpkin Pie'];self.assertEqual(count(left)['b','B'],3)
        hidden={('a',28436,0,'')};self.assertEqual(set(supply_manager.request_stock(inventory,hidden)['Slice of Pumpkin Pie']),{('b','B')})
        self.assertEqual(supply_manager.trading_characters([{'who':'Mule'},{'who':'@storage'},{'who':'A'}],'A'),['A','Mule']);self.assertEqual(supply_manager.trading_characters([{'who':'@storage'}],'A'),['A'])
    def test_an_amount_comes_from_the_fewest_characters_and_trades(self):
        sm=supply_manager;chest=sm.INVENTORY_STORAGE;bases={'a':'A','b':'B'};pick=lambda places,n,used=None:sm.spread_amount({w:[250]*c for w,c in places.items()},n*250,bases,used)
        places={('a','A'):2,('a',chest):3,('a','Mule'):8,('b','B'):5,('b','Pack'):4}
        self.assertEqual(sum(pick(places,5).values()),1250);self.assertEqual(len({w[0] for w in pick(places,5)}),1)
        self.assertEqual(pick(places,8),{('a','Mule'):2000});self.assertEqual({w[1] for w in pick(places,11)},{'Mule',chest})  # the chest goes along with any character
        self.assertEqual(pick(places,4,{('b','Pack'):2}),{('b','Pack'):1000})  # trades something else anyway
        self.assertEqual(pick(places,99),{w:c*250 for w,c in places.items()})
        # Two characters either way: 7 + 5 stacks are two trades, 8 + 4 would be three.
        self.assertEqual(sorted(pick({('a','A'):8,('b','B'):8},12).values()),[1250,1750])
        self.assertEqual(sm.spread_amount({('a','A'):[250,43],('b','B'):[30]},280,bases),{('a','A'):280})
    def test_a_picked_amount_is_never_worse_than_trying_everything(self):
        import itertools,random
        sm=supply_manager;rnd=random.Random(5);bases={'a':'A','b':'B'};tried=0
        def cost(taken,used):
            load=sm.trade_load([(*w,-(-q//250)) for w,q in taken.items()],bases);trades=lambda n:-(-n//sm.TRADE_SLOTS)
            return sum(w not in used for w in load),sum(trades(used.get(w,0)+n)-trades(used.get(w,0)) for w,n in load.items())
        while tried<40:
            places={(a,w):rnd.choice((0,1,2,8)) for a in 'ab' for w in (sm.INVENTORY_STORAGE,bases[a],'Mule')};places={w:n for w,n in places.items() if n}
            options=list(itertools.product(*[range(n+1) for n in places.values()]))
            if len(options)>2500 or sum(places.values())<2:continue
            tried+=1;n=rnd.randint(1,sum(places.values())-1);used=rnd.choice(({},{('a','Mule'):3}));taken=sm.spread_amount({w:[250]*c for w,c in places.items()},n*250,bases,used)
            self.assertEqual(sum(taken.values()),n*250)
            self.assertEqual(cost(taken,used),min(cost({w:x*250 for w,x in zip(places,o) if x},used) for o in options if sum(o)==n),(places,n,used))
    def test_stacks_are_for_white_consumables_gems_tomes_and_materials(self):
        item=lambda category,rarity='White',stackable=True:{'category':category,'rarity':rarity,'stackable':stackable,'model':1}
        self.assertEqual([supply_manager.by_stacks(i) for i in (item('Consumables'),item('Consumables','Gold'),item('DoA Gems','Gold'),item('Tomes'),item('Materials'),item(''),item('Materials',stackable=False))],[True,False,True,True,True,False,False])
    def test_turtle_stones_are_counted_one_by_one(self):
        sm=supply_manager;row=lambda n,slot,name='Jadeite Summoning Stone',model=30966:self.line(model,9,n,name=name,flags=0x80001,slot=slot);name='Jadeite Summoning Stone'
        files={'inv_A___storage.tsv':self.snapshot('@storage','2026-12-23 10:00:00',row(50,1),row(8,2),row(249,3,'Golden Egg',22752)),'inv_A__A.tsv':self.snapshot('A','2026-12-23 10:00:00',row(3,1))}
        inventory=sm.build_inventory(files,{'a':['A']});stock=sm.request_stock(inventory);self.assertEqual(set(stock),{name})  # 249 eggs are no full stack
        self.assertEqual({w:sum(k.values()) for w,k in stock[name].items()},{('a','@storage'):58,('a','A'):3})
        kind=next(iter(stock[name]['a','@storage']));left=sm.request_stock(inventory,reserved={('a','@storage',*kind[:3]):20})[name];self.assertEqual(sum(left['a','@storage'].values()),38)
        for query in ('turtle','Turtles','turtle stones','TURTLE STONE','jadeite','jadeite stones','jadeite summoning stone'):self.assertEqual(sm.named_items(query,stock),[name],query)
        self.assertEqual([isinstance(n,sm.Stacks) for text in ('trade me 2 turtle','trade me 2 stacks of turtle','trade me a full stack of turtle') for n,_ in sm.parse_requests(text)],[False,True,True])
    def test_amounts_are_named_in_stacks_only_for_white_consumables(self):
        sm=supply_manager;self.assertEqual([sm.amount_text(n,True) for n in (3,250,300,750,250000)],['3','1 stack','1 stack + 50','3 stacks','1,000 stacks']);self.assertEqual(sm.amount_text(1250,False),'1,250')
        item=lambda model,n,name,stacks=False:{'model':model,'extra':0,'code':'','name':name,'quantity':n,'stacks':stacks}
        self.assertEqual(sm.job_contents([item(1,250,'Pie',True),item(1,500,'Pie',True)]),('3 stacks of Pie',['3 stacks of Pie']))
        self.assertEqual(sm.job_contents([item(2,20,'Stone')])[0],'20 × Stone');self.assertEqual(sm.job_contents([item(1,250,'Pie',True),item(2,20,'Stone')]),('2 items',['1 stack of Pie','20 × Stone']))
        job={'id':'x','kind':'trade','after':'farm','partner':'Pal','district':[0,0,1],'items':[{**item(2,20,'Stone'),'who':'A'}]}
        self.assertNotIn('once',sm.inventory_job_text(job));self.assertIn('\r\nonce\t1\r\n',sm.inventory_job_text({**job,'once':True}))
    def test_starter_weapons_stay(self):
        item=supply_manager.describe_item([1,1,6124,32,2621,1,0,1,0,0,'','Starter Daggers',''])
        self.assertTrue(supply_manager.stays_put([1,1,6124,32],item,'A',set(),()));self.assertFalse(supply_manager.stays_put([1,1,6124,32],{**item,'name':'Daggers'},'A',set(),()))
    def test_ectos_are_never_organized(self):
        sm=supply_manager;ecto=lambda slot,n=250,bag=1:[bag,slot,930,11,2621,n,0,537395713,0,0,'00100825000000C0','Glob of Ectoplasm','']
        corn=lambda slot,bag=1:[bag,slot,28431,9,2621,250,0,0x80001,0,0,'','Candy Corn','']
        inventory={a:{'roster':[main,who],'places':{main:{'slots':20,'rows':rows},who:{'slots':20,'rows':held},'@storage':{'slots':100,'rows':chest}}} for a,main,who,rows,held,chest in (
            ('A','MainA','One',[ecto(1,7)],[ecto(1),corn(2)],[ecto(1,bag=8),corn(2,8)]),('B','MainB','Two',[corn(1)],[corn(1),corn(2)],[ecto(1,110,8)]))}
        mains={'A':'MainA','B':'MainB'};named=lambda moves:{m['kind'] if isinstance(m,dict) else m[0] for m in moves};key=sm.kind_key(sm.describe_item(ecto(1)))
        plan=sm.plan_layout(inventory,mains);self.assertTrue(plan['moves']);self.assertNotIn(key,named(plan['moves']))
        found=sm.open_space_goal(inventory,mains,every=True);self.assertTrue(found['moves']);self.assertNotIn(key,named(found['moves']))
        self.assertFalse(any(key in place for places in found['goal']['places'].values() for place in places.values()))
    def test_chest_panes_count_only_when_they_are_usable(self):
        slots=lambda *bags:supply_manager.chest_slots({'slots':125,'rows':[[bag,1] for bag in bags]})
        self.assertEqual([slots(),slots(6,8),slots(8,11),slots(12)],[100,100,100,125]);self.assertEqual(supply_manager.chest_slots({'slots':75,'rows':[]}),75)
    def test_no_trade_goes_to_a_character_with_full_bags(self):
        cake=lambda bag,slot:[bag,slot,22269,9,2621,250,0,0x80001,0,0,'','Cupcake','']
        def jobs(used):
            place=lambda who,rows,slots:{'who':who,'updated':'','gold':0,'rows':rows,'slots':slots,'pack':0}
            junk=[[1,n,5899,29,2621,1,0,1,0,0,'','Kit',''] for n in range(1,used+1)]
            inventory={'A':{'places':{'MainA':place('MainA',[],60),'@storage':place('@storage',[cake(8,1)],100)},'roster':[]},
                       'B':{'places':{'MainB':place('MainB',junk,60),'Mule':place('Mule',[],45),'@storage':place('@storage',[],100)},'roster':[]}}
            key=supply_manager.kind_key(supply_manager.describe_item(cake(8,1)))
            goal={'kinds':{key:{'model':22269,'extra':0,'code':'','name':'Cupcake','stack':250,'weapon':False}},'mains':{'A':'MainA','B':'MainB'},'hidden':[],'crafters':[],
                  'places':{'A':{'MainA':{},'@storage':{}},'B':{'MainB':{},'Mule':{key:250},'@storage':{}}}}
            return [(j['kind'],j['account'],j['to']) for j in supply_manager.next_layout_jobs(supply_manager.LayoutState(inventory,goal))]
        self.assertEqual(jobs(53),[('trade','A','B')]);self.assertEqual(jobs(54),[])

    def test_a_trade_that_needs_emptied_slots_says_so(self):
        row=lambda slot,model,name:[8+(slot-1)//25,(slot-1)%25+1,model,9,2621,250,0,0x80001,0,0,'',name,'']
        def flags(used):
            place=lambda who,rows,slots:{'who':who,'updated':'','gold':0,'rows':rows,'slots':slots,'pack':0}
            corn=[row(n,28431,'Corn') for n in range(1,3)];junk=[[*row(n,5899,'Kit')[:3],29,2621,1,0,1,0,0,'','Kit',''] for n in range(3,used+1)]
            inventory={'A':{'places':{'MuleA':place('MuleA',[],45),'@storage':place('@storage',corn+junk,100)},'roster':[]},
                       'B':{'places':{'MuleB':place('MuleB',[],45),'@storage':place('@storage',[row(1,22269,'Cupcake'),row(2,22269,'Cupcake')],100)},'roster':[]}}
            keys={name:supply_manager.kind_key(supply_manager.describe_item(row(1,model,name))) for name,model in (('Corn',28431),('Cupcake',22269))}
            goal={'kinds':{keys[n]:{'model':m,'extra':0,'code':'','name':n,'stack':250,'weapon':False} for n,m in (('Corn',28431),('Cupcake',22269))},'mains':{},'hidden':[],'crafters':[],
                  'places':{'A':{'MuleA':{keys['Cupcake']:500},'@storage':{}},'B':{'MuleB':{keys['Corn']:500},'@storage':{}}}}
            return [(j['account'],j['after_gifts']) for j in supply_manager.next_layout_jobs(supply_manager.LayoutState(inventory,goal))]
        self.assertEqual(flags(50),[('A',False),('B',False)]);self.assertEqual(flags(100),[('A',False),('B',True)])

    def test_layout_is_carried_out_step_by_step(self):
        import random
        names=[('Cupcake',22269,9),('Corn',28431,9),('Kabob',17060,9),('Soup',17061,9),('Essence',24859,9),('Tome',21796,9),('Kit',5899,29),('Dust',929,11),('Shield',780,24),('Sword',781,24),('Grip',900,8)]
        for seed in range(25):
            rnd=random.Random(seed);inventory={}
            for a in 'ABC':
                places={}
                for who,slots,fill in (('Main'+a,60,12),*((a+str(n),45,rnd.choice((10,40,45))) for n in range(4)),('@storage',125,rnd.choice((20,70,100)))):
                    rows=[];favorite=rnd.choice(names)
                    for n in range(1,fill+1):
                        name,model,kind=favorite if rnd.random()<.6 else rnd.choice(names);stack=kind in (9,11)
                        rows.append([8 if who=='@storage' else 1,n,model,kind,2621,rnd.choice((250,250,rnd.randint(1,250))) if stack else 1,0,0x80001 if stack else 1,int(rnd.random()<.03),0,'' if stack else '%08d'%rnd.randint(0,30),name,''])
                    pack=0 if who=='@storage' else rnd.choice((0,5,10))
                    rows+=[[5,n,780,24,2621,1,0,1,0,0,'%08d'%rnd.randint(0,30),'Shield',''] for n in range(1,rnd.randint(0,pack)+1)]
                    places[who]={'who':who,'updated':'','gold':0,'rows':rows,'slots':slots,'pack':pack}
                inventory[a]={'places':places,'roster':[]}
            mains={a:'Main'+a for a in 'ABC'};count=lambda:sorted(collections.Counter((r[2],r[10],r[8]) for d in inventory.values() for p in d['places'].values() for r in p['rows'] for _ in range(r[5])).items())
            before=count();plan=supply_manager.plan_layout(inventory,mains,crafters={'C'});goal=json.loads(json.dumps(supply_manager.layout_goal(inventory,plan,mains,(),{'C'})))
            for step in range(60):
                state=supply_manager.LayoutState(inventory,goal);jobs=supply_manager.next_layout_jobs(state)
                if not jobs:break
                self.play(inventory,jobs)
                for d in inventory.values():
                    for p in d['places'].values():self.assertEqual(len({(r[0],r[1]) for r in p['rows']}),len(p['rows']));self.assertLessEqual(sum(r[0]!=5 for r in p['rows']),p['slots'])
            self.assertEqual(count(),before,'nothing lost or doubled');self.assertEqual(supply_manager.LayoutState(inventory,goal).missing(),0,seed)
    def test_layout_follows_the_users_choices(self):
        accounts={'A':{'MainA':(20,[]),'One':(20,[('Cupcake',20)]),'Two':(20,[('Corn',20)]),'@storage':(50,[])}}
        plan,at=self.layout(accounts);self.assertFalse(plan['moves'])
        cake=supply_manager.item_theme(supply_manager.describe_item([1,1,22269,9,2621,1,0,0x80001,0,0,'','Cupcake','']))[0]
        plan,at=self.layout(accounts,options={'pins':{cake:[['A','Two']]}});self.assertEqual((at('A','One'),at('A','Two')),({'Corn':20},{'Cupcake':20}))
        plan,at=self.layout(accounts,options={'use':[['A','One',False]]});self.assertEqual((at('A','One'),at('A','Two')),({},{'Corn':20}))
        plan,at=self.layout(accounts,hidden={('A',22269,0,'')});self.assertEqual(plan['characters'][('A','One')]['fixed'],20)
        self.assertEqual([supply_manager.estimated_slots(r) for r in ([],[[2,9],[3,1]],[[3,14],[4,15],[2,7]])],[45,50,60])
        self.assertTrue(supply_manager.valid_plan_options({'use':[['a','b',True]],'pins':{'k':[['a','b']]}}))
        for bad in ('x',{'use':[['a','b',1]]},{'pins':{'k':[['a']]}},{'more':1}):self.assertFalse(supply_manager.valid_plan_options(bad))
    def test_characters_gone_from_the_account_are_dropped(self):
        files={'inv_A__Gone.tsv':self.snapshot('Gone','2026-12-20 10:00:00',self.line(1,11,5)),
               'inv_A___roster.tsv':'#roster\t1\t2026-12-23 10:00:00\r\nA\r\n'}
        self.assertEqual(supply_manager.build_inventory(files,{'A':['A']})['A']['places'],{})
    def test_only_tradable_items_are_available(self):
        inventory=self.inventory();item=supply_manager.inventory_groups(inventory,'cupcake')[0]['item']
        self.assertEqual(supply_manager.available_quantity(inventory,'Main One','Main One',item),270)
        for extra in (dict(custom=1),dict(equipped=1),dict(flags=0x101)):
            row=self.snapshot('A','2026-12-23 10:00:00',self.line(780,24,code=self.DEMON,**extra))
            other=supply_manager.build_inventory({'inv_A__A.tsv':row},{'A':['A']});group=supply_manager.inventory_groups(other)[0]
            self.assertTrue(group['item']['blocked']);self.assertEqual(supply_manager.available_quantity(other,'A','A',group['item']),0)
    def test_job_file_and_status_round_trip(self):
        job={'id':'ab','kind':'trade','after':'farm','partner':'My Bank','district':[0,0,1],
             'items':[{'who':'@storage','model':22269,'extra':0,'quantity':30,'code':'','name':'Birthday\tCupcake'}]}
        self.assertEqual(supply_manager.inventory_job_text(job).split('\r\n'),['id\tab','kind\ttrade','after\tfarm','partner\tMy Bank',
            'district\t0\t0\t1','item\t@storage\t22269\t0\t30\t\tBirthday Cupcake',''])
        status=supply_manager.parse_job_status('id\tab\r\nstate\tpartial\r\ntext\tTraded 1 of 2\r\nerror\tNo room\r\nitem\t0\t30\r\n')
        self.assertEqual((status['id'],status['state'],status['errors'],status['items']),('ab','partial',['No room'],{0:30}))


if __name__ == "__main__":
    unittest.main()


class MarketPriceTests(unittest.TestCase):
    def write_market(self, text):
        import tempfile
        handle = tempfile.NamedTemporaryFile("w", suffix=".ini", delete=False, encoding="utf-8")
        handle.write(text)
        handle.close()
        self.addCleanup(Path(handle.name).unlink)
        return handle.name

    def test_res_scrolls_are_crafted_at_alcus(self):
        self.assertEqual(RECIPES["Res Scrolls"]["trader"], "Alcus Nailbiter")

    def test_reads_prices_published_by_the_bot(self):
        from supply_manager import read_market_prices
        path = self.write_market(
            "[Market]\nBones=330\nPlantFibres=1700\nDust=410\nEcto=16000\n"
            "Updated=2026/11/21 19:00:00\nSource=Cinco De T A C O\n")
        market = read_market_prices(path)
        self.assertEqual(market["materials"], {"bones": 330, "plant_fibers": 1700, "dust": 410})
        self.assertEqual(market["ecto"], 16000)
        self.assertEqual(market["source"], "Cinco De T A C O")

    def test_missing_or_broken_file_gives_no_prices(self):
        from supply_manager import read_market_prices
        self.assertEqual(read_market_prices("does-not-exist.ini"), {})
        self.assertEqual(read_market_prices(self.write_market("not an ini")), {})

    def test_live_prices_flow_into_item_costs(self):
        from supply_manager import apply_market_prices
        market = {"materials": {"dust": 400, "feathers": 150}, "ecto": 16000,
                  "updated": "2026/11/21 19:00:00", "source": "El Stabbito T A C O"}
        base = {"material_prices_per_10": {"bones": 300, "iron": 260}}
        cfg = apply_market_prices(base, market)
        self.assertEqual(cfg["material_prices_per_10"],
                         {"bones": 300, "plant_fibers": 0, "dust": 400, "feathers": 150, "iron": 260})
        self.assertEqual(cfg["ecto_price"], 16000)
        self.assertEqual(cfg["market_source"], "El Stabbito T A C O")
        self.assertEqual(production_costs(cfg)["Essence of Celerity"]["total"], 5 * 400 + 5 * 150 + 250)

    def test_empty_market_leaves_config_unchanged(self):
        from supply_manager import apply_market_prices
        base = normalize_config({"ecto_price": 15000})
        self.assertEqual(apply_market_prices(base, {}), base)
