package state;

import ap.PacketTypes.NetworkItem;
import ap.Client;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;

using flixel.util.FlxSpriteUtil;

class APConnectingSubState extends FlxSubState
{
	private var _ap:Client;
	private var _items:Array<NetworkItem> = [];

	public var result(default, null):Null<String> = null;
	private var _startedAt:Float;
	private var _connectingText:FlxText;
	public var phase(default, null):String = "Opening secure socket";
	public var slotData(default, null):Dynamic = null;
	public var items(get, null):Array<NetworkItem>;

	public function new(ap:Client)
	{
		super(FlxColor.fromRGBFloat(0, 0, 0, .5));
		_ap = ap;
		_startedAt = haxe.Timer.stamp();
	}

	private function get_items()
		return _items.slice(0);

	override function create()
	{
		var t = BumpStikGame.g().i18n.tr;

		var connectingText = new FlxText(0, 0, Math.min(320, flixel.FlxG.width - 48), t("menu/ap/connecting") + "\nOpening secure socket\n15s remaining", 16);
		connectingText.alignment = CENTER;
		_connectingText = connectingText;
		connectingText.color = FlxColor.WHITE;

		var cancelButton = new FlxButton(0, 0, t("base/dlg/cancel"), () ->
		{
			result = "Cancel";
		});
		TouchButtons.resize(cancelButton);

		var backdrop = new FlxSprite(-11, -11);
		backdrop.makeGraphic(Math.round(connectingText.width + 22), Math.round(connectingText.height + cancelButton.height + 27), FlxColor.TRANSPARENT);
		backdrop.drawRoundRect(1, 1, backdrop.width - 2, backdrop.height - 2, 20, 20, FlxColor.BLACK, {color: FlxColor.WHITE, thickness: 3});

		backdrop.screenCenter();
		for (item in [connectingText, cancelButton])
			item.screenCenter(X);

		connectingText.y = backdrop.y + 5;
		cancelButton.y = connectingText.y + connectingText.height + 5;

		for (item in [backdrop, connectingText, cancelButton])
		{
			item.x = Math.round(item.x);
			item.y = Math.round(item.y);
			add(item);
		}

		_ap.onSlotRefused.add(onSlotRefused);
		_ap.onSocketConnected.add(onSocketConnected);
		_ap.onRoomInfo.add(onRoomInfo);
		_ap.onSocketDisconnected.add(onSocketDisconnected);
		_ap.onSocketError.add(onSocketError);
		_ap.onSlotConnected.add(onSlotConnected);
		_ap.onItemsReceived.add(onItemsReceived);

		super.create();
	}

	function onSlotRefused(errors:Array<String>)
	{
		trace("Slot refused", errors);
		if (result == null)
			result = errors.length > 0 ? errors[0] : "Disconnected";
	}

	function onSocketConnected()
		phase = "Waiting for room information";

	function onRoomInfo()
		phase = "Signing into the player slot";

	function onSocketDisconnected()
	{
		if (result == null)
		{
			phase = "Connection lost; retrying WSS";
		}
	}

	function onSocketError(message:String)
	{
		if (result == null)
			phase = "Socket failed; retrying WSS";
	}

	function onSlotConnected(slotData:Dynamic)
	{
		if (result != null)
			return;
		trace("Connected");
		result = "Connected";
		this.slotData = slotData;
	}

	function onItemsReceived(items:Array<NetworkItem>)
		_items = _items.concat(items);

	override function destroy()
	{
		_ap.onSlotRefused.remove(onSlotRefused);
		_ap.onSocketConnected.remove(onSocketConnected);
		_ap.onRoomInfo.remove(onRoomInfo);
		_ap.onSocketDisconnected.remove(onSocketDisconnected);
		_ap.onSocketError.remove(onSocketError);
		_ap.onSlotConnected.remove(onSlotConnected);
		_ap.onItemsReceived.remove(onItemsReceived);
		super.destroy();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		var remaining = Math.max(0, Math.ceil(15 - (haxe.Timer.stamp() - _startedAt)));
		_connectingText.text = 'Connecting...\n$phase\n${remaining}s remaining';
		if (result == null && remaining == 0)
			result = "Timeout";
		if (result != null)
		{
			close();
			return;
		}
		try {
			_ap.poll();
		} catch (e:Dynamic) {
			result = "ClientError";
		}
	}
}
