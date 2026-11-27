package components.archipelago;

import ap.Client;
import ap.PacketTypes.NetworkItem;

/** Activity and confirmed progress. Scouting reads completed checks only. **/
class APActivity
{
	private var client:Client;
	private var entries:Map<String, Dynamic> = [];
	private var visible = false;
	private var requested:Map<Int, Bool> = [];
	private var allLocations:Map<Int, Bool> = [];
	private var confirmedLocations:Map<Int, Bool> = [];
	private var pendingLocations:Map<Int, Bool> = [];
	private var submittedLocations:Map<Int, Bool> = [];
	private var hasSnapshot = false;
	private var taskState:Dynamic = null;
	private var saveState:Dynamic = {status: "pending", time: null};

	public function saved(status:String, ?time:Float)
	{
		saveState = {status: status, time: time};
		publish();
	}

	public function unconfirmedChecks():Array<Int>
	{
		var ids = [for (id in pendingLocations.keys()) id];
		for (id in submittedLocations.keys())
			if (!ids.contains(id))
				ids.push(id);
		return ids;
	}

	public function updateTasks(level:Int, tasks:Array<APTaskV2>)
	{
		var rows:Array<Dynamic> = [];
		for (task in tasks)
		{
			if (task.type == APTaskType.LevelHeader)
				continue;
			var label = switch (task.type) {
				case Score: ["Score on one board", "Reach each score target on a single board. Your best result counts."];
				case LevelScore: ["Score this level", "Earn points across all boards in this level."];
				case TotalScore: ["Total score", "Earn points across all five levels."];
				case Cleared: ["Bumpers cleared on one board", "Match and clear bumpers on a single board."];
				case LevelCleared: ["Bumpers cleared this level", "Match and clear bumpers across all boards in this level."];
				case TotalCleared: ["Total bumpers cleared", "Match and clear bumpers across all five levels."];
				case Combo: ["Combo", "Clear at least the target number of bumpers in one match step."];
				case Chain: ["Chain", "Trigger consecutive match steps during a single move."];
				case Treasures: ["Treasure Bumpers", "Clear Treasure Bumpers. Your total carries across boards and levels."];
				case Boosters: ["Bonus Boosters", "Clear Bonus Booster bumpers. Your total carries across boards and levels."];
				case Hazards: ["Hazard Bumpers", "Clear Hazard Bumpers. Your total carries across boards and levels."];
				case AllClear: ["All Clear", "Clear the board with at least the target number of colors in play."];
				case LevelHeader: ["", ""];
			};
			rows.push({title: label[0], description: label[1], current: task.current, goal: task.curGoal,
				goals: task.goals.copy(), completedGoals: task.goalIndex, complete: task.complete});
		}
		taskState = {level: level, won: level >= 6 || level == -1, rows: rows};
		publish();
	}

	public function new(client:Client)
	{
		this.client = client;
		client.onItemsReceived.add(received);
		client.onLocationChecked.add(checked);
		client.onLocationInfo.add(scouted);
		client.onDataPackageChanged.add(_ -> publish());
		client.onSocketDisconnected.add(() -> publish());
		client.onSocketConnected.add(() -> publish());
		client.onSlotConnected.add(_ -> {
			requested = [];
			allLocations = [];
			confirmedLocations = [];
			submittedLocations = [];
			for (location in client.missingLocations)
				allLocations[location] = true;
			for (location in client.checkedLocations)
			{
				allLocations[location] = true;
				confirmedLocations[location] = true;
				pendingLocations.remove(location);
			}
			hasSnapshot = true;
			scoutChecked(client.checkedLocations);
			publish();
		});
	}

	public function show(value:Bool)
	{
		visible = value;
		publish();
	}

	function received(items:Array<NetworkItem>)
	{
		for (item in items)
		{
			var key = 'received:${item.index}';
			if (!entries.exists(key))
				entries[key] = {key: key, kind: "received", time: Date.now().getTime(), item: item};
		}
		publish();
	}

	public function sent(item:NetworkItem, recipient:Int)
	{
		if (item.player != client.slotnr)
			return;
		// ItemSend is also a server confirmation of this location, even when
		// its RoomUpdate packet arrives later.
		confirm(item.location);
		var key = 'sent:${item.location}:$recipient';
		if (!entries.exists(key))
			entries[key] = {key: key, kind: "sent", time: Date.now().getTime(), item: item, recipient: recipient};
		publish();
	}

	public function check(location:Int, queued:Bool)
	{
		if (!confirmedLocations.exists(location))
		{
			if (queued)
				pendingLocations[location] = true;
			else
			{
				submittedLocations[location] = true;
				pendingLocations.remove(location);
			}
		}
		var key = 'check:$location';
		var status = confirmedLocations.exists(location) ? "Confirmed by AP" : queued ? "Queued offline" : "Submitted to AP";
		if (!entries.exists(key))
			entries[key] = {key: key, kind: "check", time: Date.now().getTime(), location: location, status: status};
		else if (entries[key].status != "Confirmed by AP")
			entries[key].status = status;
		publish();
	}

	/** Include completed tasks waiting in the game state's send buffer. */
	public function queue(location:Int)
	{
		if (!confirmedLocations.exists(location) && !submittedLocations.exists(location))
			pendingLocations[location] = true;
		publish();
	}

	function checked(locations:Array<Int>)
	{
		for (location in locations)
			confirm(location);
		scoutChecked(locations);
		publish();
	}

	function confirm(location:Int)
	{
		allLocations[location] = true;
		confirmedLocations[location] = true;
		pendingLocations.remove(location);
		submittedLocations.remove(location);
		var key = 'check:$location';
		if (entries.exists(key))
			entries[key].status = "Confirmed by AP";
	}

	/** Scout only completed checks, without creating hints or spending points. */
	function scoutChecked(locations:Array<Int>)
	{
		var fresh = locations.filter(location -> !requested.exists(location));
		if (fresh.length == 0)
			return;
		for (location in fresh)
			requested[location] = true;
		client.LocationScouts(fresh, 0);
	}

	function scouted(items:Array<NetworkItem>)
	{
		var completed = client.checkedLocations;
		for (item in items)
			if (completed.contains(item.location))
			{
				// LocationInfo.player is the recipient; ReceivedItems.player is the sender.
				var source:NetworkItem = {item: item.item, location: item.location, player: client.slotnr, flags: item.flags};
				sent(source, item.player);
			}
	}

	function itemName(id:Int, game:String):String
	{
		var name = client.get_item_name(id, game);
		return name == "Unknown" ? 'Item #$id' : name;
	}

	function locationName(id:Int, game:String):String
	{
		var name = client.get_location_name(id, game);
		return name == "Unknown" ? 'Location #$id' : name;
	}

	function publish()
	{
		#if html5
		var total = 0, confirmed = 0, pending = 0, submitted = 0;
		for (location in allLocations.keys())
		{
			total++;
			if (confirmedLocations.exists(location))
				confirmed++;
			else if (submittedLocations.exists(location))
				submitted++;
			else if (pendingLocations.exists(location))
				pending++;
		}
		var rows:Array<Dynamic> = [];
		for (entry in entries)
		{
			var text:String;
			var detail:String;
			var flags:Int = entry.kind == "check" ? 0 : entry.item.flags;
			var classification = entry.kind == "check" ? "check" :
				(flags & 1) != 0 ? "progression" : (flags & 2) != 0 ? "useful" : (flags & 4) != 0 ? "trap" : "filler";
			if (entry.kind == "check")
			{
				text = locationName(entry.location, client.game);
				detail = entry.status;
			}
			else
			{
				var item:NetworkItem = entry.item;
				var incoming = entry.kind == "received";
				text = itemName(item.item, incoming ? client.game : client.get_player_game(entry.recipient));
				detail = (incoming ? 'From ${client.get_player_alias(item.player)}' : 'To ${client.get_player_alias(entry.recipient)}')
					+ ' · ${locationName(item.location, client.get_player_game(item.player))}';
			}
			rows.push({key: entry.key, kind: entry.kind, time: entry.time, text: text, detail: detail, flags: flags, classification: classification});
		}
		js.Browser.window.dispatchEvent(new js.html.CustomEvent("bumpstik-ap-activity", {detail: {
			scope: '${client.seed}:${client.team}:${client.slotnr}',
			slot: client.get_player_alias(client.slotnr),
			visible: visible,
			tasks: taskState,
			save: saveState,
			progress: {known: hasSnapshot, connected: client.state == ap.Definitions.State.SLOT_CONNECTED,
				total: total, confirmed: confirmed, submitted: submitted, remaining: total - confirmed - submitted,
				pending: pending, unfinished: total - confirmed - submitted - pending},
			rows: rows
		}}));
		#end
	}
}
