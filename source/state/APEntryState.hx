package state;

import ap.PacketTypes.NetworkItem;
import haxe.DynamicAccess;
import Main.I18nFunction;
import ap.Client;
import components.archipelago.APGameState;
import components.archipelago.BumpStikClient;
import components.dialogs.DialogBox;
import flixel.FlxG;
import flixel.FlxState;
import flixel.addons.ui.FlxInputText;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;
import flixel.util.FlxSave;

private enum APConnState
{
	Entry;
	Connecting;
	Ready(ap:Client, slotData:Dynamic, ?items:Array<NetworkItem>);
}

class APEntryState extends FlxState
{
	static final wsCheck = ~/^wss?:\/\//;

	private var _hostInput:FlxInputText;
	private var _portInput:FlxInputText;
	private var _slotInput:FlxInputText;
	private var _pwInput:FlxInputText;

	/** I18n function. **/
	private var _t:I18nFunction;

	private var _tabOrder:Array<FlxInputText> = [];

	private var _state = Entry;
	private var _afterConnect:Void->Void = null;

	override function create()
	{
		_t = BumpStikGame.g().i18n.tr;

		// TODO: Reset and/or Clear button
		var apGames = new FlxSave();
		apGames.bind("apGames");
		var lastGame:DynamicAccess<String> = apGames.data.lastGame;
		if (lastGame == null)
			lastGame = {
				server: "archipelago.gg",
				port: "38281",
				slot: ""
			};
		apGames.destroy();

		var titleText = new FlxText(20, 0, 0, "Archipelago", 22);
		titleText.alignment = CENTER;
		titleText.screenCenter(X);
		add(titleText);

		var playButton = new FlxButton(0, 0, _t("base/play"), onPlay);
		TouchButtons.resize(playButton, TouchButtons.pairWidth());
		// playButton.onUp.sound = FlxG.sound.load(AssetPaths.select__wav);
		playButton.x = (FlxG.width / 2) - 10 - playButton.width;
		playButton.y = FlxG.height - playButton.height - 10;
		add(playButton);

		var backButton = new FlxButton(0, 0, _t("base/back"), onBack);
		TouchButtons.resize(backButton, TouchButtons.pairWidth());
		backButton.onUp.sound = FlxG.sound.load(AssetPaths.mback__wav);
		backButton.x = (FlxG.width / 2) + 10;
		backButton.y = FlxG.height - backButton.height - 10;
		add(backButton);

		var fieldX = Math.max(120, FlxG.width / 2 - 10);
		var fieldWidth = Math.floor(Math.min(250, FlxG.width - fieldX - 16));
		var labelX = Math.max(16, fieldX - 110);
		var hostLabel = new FlxText(labelX, 80, 0, _t("menu/ap/host"), 16);
		_hostInput = new FlxInputText(fieldX, 80, fieldWidth, lastGame["server"], 18, FlxColor.WHITE, FlxColor.GRAY);
		add(hostLabel);
		add(_hostInput);

		var portLabel = new FlxText(labelX, 140, 0, _t("menu/ap/port"), 16);
		_portInput = new FlxInputText(fieldX, 140, fieldWidth, lastGame["port"], 18, FlxColor.WHITE, FlxColor.GRAY);
		_portInput.filterMode = FlxInputText.ONLY_NUMERIC;
		_portInput.maxLength = 6;
		add(portLabel);
		add(_portInput);

		var slotLabel = new FlxText(labelX, 200, 0, _t("menu/ap/slot"), 16);
		_slotInput = new FlxInputText(fieldX, 200, fieldWidth, lastGame["slot"], 18, FlxColor.WHITE, FlxColor.GRAY);
		add(slotLabel);
		add(_slotInput);

		var pwLabel = new FlxText(labelX, 260, 0, _t("menu/ap/pw"), 16);
		_pwInput = new FlxInputText(fieldX, 260, fieldWidth, "", 18, FlxColor.WHITE, FlxColor.GRAY);
		_pwInput.passwordMode = true;
		add(pwLabel);
		add(_pwInput);

		_tabOrder = [_hostInput, _portInput, _slotInput, _pwInput];

		super.create();
	}

	function onPlay()
	{
		inline function postError(str:String, ?vars:Map<String, Dynamic>)
			openSubState(new DialogBox(_t('menu/ap/error/$str', vars), {
				title: _t("base/error"),
				titleColor: FlxColor.fromRGBFloat(1, .5, .5),
				defAccept: Close,
				defCancel: Close
			}));

		var port = Std.parseInt(_portInput.text);
		if (_hostInput.text == "")
			postError('noHost');
		else if (_portInput.text == "")
			postError('noPort');
		else if (!~/^\d+$/.match(_portInput.text))
			postError('portNonNumeric');
		else if (port <= 0 || port > 65535)
			postError('portOutOfRange');
		else if (_slotInput.text == "")
			postError('noSlot');
		else
		{
			var uri = '${_hostInput.text}:${_portInput.text}';
			if (!wsCheck.match(uri))
				uri = 'wss://$uri';
			#if html5
			// Pages is served over HTTPS; browsers block insecure WebSockets.
			if (StringTools.startsWith(uri, "ws://"))
				uri = "wss://" + uri.substr(5);
			#end

			_state = Connecting;
			var ap:BumpStikClient;
			try {
				ap = new BumpStikClient(_slotInput.text, "Bumper Stickers", uri, _pwInput.text.length > 0 ? _pwInput.text : null);
			} catch (e:Dynamic) {
				_state = Entry;
				postError("connectionFailed", ["server" => uri, "stage" => "Creating the connection"]);
				return;
			}
			var previousAutoPause = FlxG.autoPause;
			FlxG.autoPause = false;

			var connectSubState = new APConnectingSubState(ap);
			connectSubState.closeCallback = () ->
			{
				// FlxState clears its subState after the close callback returns.
				// Wait until the parent update to open a replacement dialog.
				_afterConnect = () -> {
				FlxG.autoPause = previousAutoPause;
				_state = Entry;
				switch (connectSubState.result)
				{
					case "Connected":
						var apGames = new FlxSave();
						apGames.bind("apGames");
						apGames.data.lastGame = {
							server: _hostInput.text,
							port: _portInput.text,
							slot: _slotInput.text
						};
						apGames.close();

						_state = Ready(ap, connectSubState.slotData, connectSubState.items);
					case "Disconnected":
						postError("connectionReset");
					case "SocketError" | "Timeout":
						postError(connectSubState.result == "Timeout" ? "connectionTimeout" : "connectionFailed", ["server" => uri, "stage" => connectSubState.phase]);
					case "ClientError":
						postError("clientError", ["stage" => connectSubState.phase]);
					case "Cancel":
					case x = "InvalidSlot" | "InvalidGame":
						postError(x, ["name" => _slotInput.text]);
					case x = "IncompatibleVersion" | "InvalidPassword" | "InvalidItemsHandling":
						postError(x);
					case x:
						postError("default", ["error" => x]);
				};
				if (_state == Entry)
					ap.disconnect_socket();
				};
			}

			openSubState(connectSubState);
		}
	}

	function onBack()
		FlxG.switchState(new MenuState());

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (_afterConnect != null)
		{
			var finish = _afterConnect;
			_afterConnect = null;
			finish();
		}
		switch (_state)
		{
			case Ready(ap, slotData, items):
				FlxG.switchState(new APGameState(ap, slotData, items));
				_state = Entry; // shouldn't affect anything but will prevent multiple creation of game state
			default:
		}
	}

	// override function update(elapsed:Float)
	// {
	// 	super.update(elapsed);
	// 	if (FlxG.keys.anyJustPressed([TAB, ENTER]))
	// 	{
	// 		var curFocus:Null<FlxInputText> = null;
	// 		for (textbox in _tabOrder)
	// 			if (textbox.hasFocus)
	// 				curFocus = textbox;
	// 		if (curFocus != null)
	// 		{
	// 			if (FlxG.keys.anyJustPressed([ENTER]))
	// 			{
	// 				// connect to the server
	// 			}
	// 			else // it's TAB
	// 			{
	// 				var focusIndex = _tabOrder.indexOf(curFocus);
	// 				trace('Focus found on TAB event at index $focusIndex');
	// 				if (FlxG.keys.checkStatus(SHIFT, PRESSED))
	// 					focusIndex += _tabOrder.length - 1;
	// 				else
	// 					focusIndex++;
	// 				curFocus.hasFocus = false;
	// 				curFocus.text = curFocus.text.substr(0, curFocus.text.length - 1);
	// 				_tabOrder[focusIndex % _tabOrder.length].hasFocus = true;
	// 			}
	// 		}
	// 		else
	// 			trace("Focus not found");
	// 	}
	// }
}
