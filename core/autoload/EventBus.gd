extends Node

@warning_ignore("unused_signal")
signal reputation_changed(new_value)


@warning_ignore("unused_signal")
signal item_requested(item_id: String)


@warning_ignore("unused_signal")
signal opened_for_editing(item_id: String, node: Node)
@warning_ignore("unused_signal")
signal closed_editing


@warning_ignore("unused_signal")
signal request_open_editor(item_id)


# Объявляем сигнал, который будем отправлять при запросе на закрытие
@warning_ignore("unused_signal")
signal close_requested

@warning_ignore("unused_signal")
signal document_fully_censored(item_id: String)


@warning_ignore("unused_signal")
signal upgrade_bought(upgrade_id: String)


@warning_ignore("unused_signal")
signal edit_tool_mode_changed(mode: String) # "erase" или "rewrite"

@warning_ignore("unused_signal")
signal item_edited(item_node: Node)


@warning_ignore("unused_signal")
signal chars_erased(amount: int)

@warning_ignore("unused_signal")
signal chars_rewritten(amount: int)

@warning_ignore("unused_signal")
signal item_shredded(item_id: String)

@warning_ignore("unused_signal")
signal quests_updated

@warning_ignore("unused_signal")
signal quest_completed(quest_data: Dictionary)

@warning_ignore("unused_signal")
signal item_placed_in_tray(item_id: String)

@warning_ignore("unused_signal")
signal item_typed(item_id: String)

@warning_ignore("unused_signal")
signal item_trashed(item_id: String)
