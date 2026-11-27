package components.archipelago;

import ap.Definitions.OfflineQueueType;
import ap.Client;

class BumpStikClient extends Client
{
	public var _slotName:String;

	public var _password:Null<String>;
	public var activity(default, null):APActivity;

	public var checkQueue(get, null):Array<OfflineQueueType> = [];

	public function new(slotName:String, game, uri, ?password)
	{
		super('BumpStik-${slotName}', game, uri);
		_slotName = slotName;
		_password = password;
		activity = new APActivity(this);
		onRoomInfo.add(onRoomInfoH, -100);
		// hxArchipelago 0.9.0 inverts its missing-package check, and its
		// RoomInfo-time request is rejected until SLOT_CONNECTED anyway.
		// Request names once authenticated, including the other players' games.
		onSlotConnected.add(_ -> {
			var games:Array<String> = [this.game];
			for (slot in _slotInfo)
				if (slot.game != null && !games.contains(slot.game))
					games.push(slot.game);
			GetDataPackage(games);
		});
		//onSlotConnected.add(onSlotConnectedH);
	}

	// public function get_checkQueue()
	// 	return this.checkQueue.slice(0);
	public function get_checkQueue()
		return this._offlineQueue.slice(0);

	// function onSlotConnectedH(_)
	// {
	// 	if (_offlineQueue.length > 0)
	// 	{
	// 		super.LocationChecks(_offlineQueue);
	// 		_offlineQueue = [];
	// 	}
	// }

	private function onRoomInfoH()
	{
		#if debug
		var tags = ["AP", "Testing"];
		#else
		var tags = ["AP"];
		#end
		ConnectSlot(_slotName, _password, 0x7, tags, {major: 0, minor: 5, build: 0});
	}

	#if html5
	/** Observe ItemSend packets without mistaking a Hint for a delivery. */
	override function onmessage(message:hx.ws.Types.MessageType)
	{
		super.onmessage(message);
		if (activity == null)
			return;
		switch (message)
		{
			case StrMessage(content):
				try {
					var packets:Array<Dynamic> = haxe.Json.parse(content);
					for (packet in packets)
						if (packet.cmd == "PrintJSON" && packet.type == "ItemSend" && packet.item != null && packet.receiving != null)
							activity.sent(packet.item, packet.receiving);
				} catch (_:Dynamic) {} // Logging must never interrupt the protocol client.
			default:
		}
	}

	/** The upstream close handler toggles WS/WSS before a first connection.
		HTTPS browsers cannot use its WS fallback. Keep retries on WSS. */
	override function onclose()
	{
		var wasConnected = state > ap.Definitions.State.SOCKET_CONNECTING;
		state = ap.Definitions.State.DISCONNECTED;
		_ws = null;
		if (wasConnected)
			onSocketDisconnected.dispatch();
	}
	#end

	public override function LocationChecks(locations:Array<Int>):Bool
	{
		var queued = state != ap.Definitions.State.SLOT_CONNECTED;
		var accepted = super.LocationChecks(locations);
		if (accepted && activity != null)
			for (location in locations)
				activity.check(location, queued);
		return accepted;
	}

	// public override function LocationChecks(locations:Array<Int>):Bool
	// {
	// 	if (state == SLOT_CONNECTED)
	// 		return super.LocationChecks(locations);
	// 	else
	// 	{
	// 		checkQueue = checkQueue.concat(locations);
	// 		return false;
	// 	}
	// }
}
