extends "res://tests/early_gate_and_night_prep_touch.gd"

func after_second_night() -> void:
	var y=game.state
	var machine:=not OS.get_cmdline_user_args().has("fence")
	var piles:=[Vector2(-4.3,1.45),Vector2(4.4,1.0),Vector2(-2.9,-1.4),Vector2(4.4,3.7)]
	for trip in range(10):
		if y.cash>=420 and y.can_close():
			break
		await earn_trip(piles[trip%piles.size()])
	check(y.day==3 and y.cash>=420 and y.can_close(),"Matched genuine late workshop earnings before choosing the upgrade")
	var before:int=y.cash
	await buy_equipment("365" if machine else "390","Equipo" if machine else "Valla")
	check((y.tool==2)==machine and y.fence==(not machine),"The original purchases are real touches")
	check(y.cash==before-(365 if machine else 390),"Nothing changes the prices")
	await go(Vector2(1.0,8.7))
	await go(Vector2(.2,5.15))
	await go(Vector2(.2,2.4))
	# A broad south-side arc around the container, not the narrow mathematical gap.
	await go(Vector2(.2,1.85))
	await go(Vector2(6.35,2.18))
	check(y.kg()==0,"Taking the roomier first leg of the aisle must not sweep the tyre stack")
	await go(Vector2(6.42,2.67))
	await go(Vector2(8.7,2.49))
	check(y.kg()==0,"Turning around the container preserves space for the actual target")
	print("BEFORE PROP at=",y.position," bag=",y.bag," kg=",y.kg())
	await go(Vector2(9.5,.4))
	await frames(115)
	var prop:int=y.bag[17]
	check((prop>0)==machine,"The same physical pile is unlocked by Cizalla, before opening Muelle")
	print("SHIFT3 heavy choice=",machine," cash=",y.cash," prop=",prop," kg=",y.kg()," energy=",y.energy," day mass=",y.day_mass)
	await go(Vector2(8.7,2.49))
	await go(Vector2(6.42,2.67))
	await go(Vector2(6.35,2.18))
	await go(Vector2(.2,1.85))
	await sell_bag()
	var comparable:int=y.cash
	var quote:int=y.passive_loss_quote()
	await go(Vector2(1.0,8.7))
	await go(y.REST)
	await frames(24)
	check(y.phase=="night" and y.day==3,"Both actual choices reach the third raid")
	await wait_for_dawn()
	check(y.day==4 and y.cash==comparable-quote and y.last_shift.stolen==quote,"The existing security quote correctly predicts idle losses with these real balances")
	print("SHIFT3 dawn choice=",machine," prep cash=",before," evening cash=",comparable," prequote=",quote," dawn=",y.cash," kg=",y.last_shift.kg)
