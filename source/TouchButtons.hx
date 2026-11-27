package;

import flixel.FlxG;
import flixel.ui.FlxButton;
import openfl.display.BitmapData;
import openfl.geom.Rectangle;

/** Consistent, finger-sized graphics and hitboxes for text buttons. **/
class TouchButtons
{
	public static function resize(button:FlxButton, width:Int = 160, height:Int = 52):FlxButton
	{
		var pixels = new BitmapData(width, height * 3, true, 0xFFB8C2D0);
		var colors = [0xFFB8C2D0, 0xFFDCE6F4, 0xFF8EA7C8];
		for (frame in 0...3)
		{
			pixels.fillRect(new Rectangle(0, frame * height, width, height), 0xFF536176);
			pixels.fillRect(new Rectangle(2, frame * height + 2, width - 4, height - 4), colors[frame]);
		}
		button.loadGraphic(pixels, true, width, height);
		button.allowSwiping = false;
		if (button.label != null)
		{
			button.label.size = 16;
			button.label.fieldWidth = width;
			for (offset in button.labelOffsets)
				offset.set(0, Math.floor((height - button.label.height) / 2));
		}
		return button;
	}

	public static function pairWidth():Int
		return Math.floor(Math.min(180, (FlxG.width - 48) / 2));
}
