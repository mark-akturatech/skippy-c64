#importonce
// Variables outside the program: the zero page and the pages below it

//----------------------------------------------------------------------------------------------------------------------
// Zero page
//----------------------------------------------------------------------------------------------------------------------
.label ptr__map_tile = $10                      // the map row get_tile_nature reads
.label ptr__work_1 = $12                        // any routine may use these two
.label ptr__work_2 = $14
.label temp__1 = $16                            // results on the way; any routine may change them
.label temp__2 = $17
.label temp__3 = $18
.label temp__4 = $19
.label data__probe_x_lo = $1A                   // the place get_tile_nature looks at, in pixels
.label data__probe_x_hi = $1B
.label data__probe_y_lo = $1C
.label data__probe_y_hi = $1D
.label data__move_x_lo = $1E                    // speed for move_entity in 1/256 pixels, signed
.label data__move_x_hi = $1F
.label data__move_y_lo = $20
.label data__move_y_hi = $21
.label temp__new_fraction = $22                 // where move_entity is about to go
.label temp__new_lo = $23
.label temp__new_hi = $24
.label temp__new_x_fraction = $55               // the same for glide_entity
.label temp__new_x = $56
.label temp__new_y_fraction = $57
.label temp__new_y = $58
.label param__blocking_tiles = $25              // TILE_ bits the entity cannot enter
.label flag__was_stopped_x = $26                // 1 when a tile stopped move_entity
.label flag__was_stopped_y = $27
.label data__camera_x_lo = $28                  // top left corner of the playfield in the world, in pixels
.label data__camera_x_hi = $29
.label data__camera_y_lo = $2A
.label data__camera_y_hi = $2B
.label data__shown_char_x = $2C                 // the same in characters, for the shown screen
.label data__shown_char_y = $2D
.label data__hidden_char_x = $2E                // and for the hidden one; column 255 when nothing is drawn there
.label data__hidden_char_y = $2F
.label idx__hidden_step = $30                   // next step of the hidden screen, SCREEN_IS_DRAWN when it is finished
.label flag__is_screen_b_shown = $31            // which screen is shown
.label flag__is_screen_swap_due = $32           // the next frame shows the other screen
.label flag__are_lower_colors_due = $33         // the lower rows still need the colors of the new screen
.label flag__is_frame_ready = $34               // a prepared frame waits to be shown
.label flag__did_frame_start = $35              // stepped when a frame has been shown
.label data__joystick_x = $36                   // the stick: -1, 0 or 1
.label data__joystick_y = $37
.label flag__is_fire_pressed = $38              // the button now, and a frame ago
.label flag__was_fire_pressed = $39
.label data__target_x_lo = $3A                  // a target in the world, in pixels
.label data__target_x_hi = $3B
.label data__target_y_lo = $3C
.label data__target_y_hi = $3D
.label data__direction_x = $3E                  // where the target is: -1, 0 or 1
.label data__direction_y = $3F
.label data__distance_x = $40                   // how far it is in pixels, 255 for more
.label data__distance_y = $41
.label data__speed_lo = $42                     // speed for set_entity_speed in 1/256 pixels
.label data__speed_hi = $43
.label idx__entity = $44                        // entity a routine works for
.label data__random_lo = $45                    // shift register of get_random
.label data__random_hi = $46
.label cnt__frame = $47                         // counts all frames
.label idx__irq_sprite = $48                    // place in the list of the next sprite to set
.label data__irq_queue_offset = $49             // which of the two sprite lists is shown: 0 or 32
.label cnt__irq_sprites = $4A                   // sprites in it
.label data__irq_free_line = $4B                // line where the next sprite is free
.label data__build_queue_offset = $4C           // which of the two sprite lists is being made
.label temp__kept_1 = $4D                       // kept by the caller while other routines run
.label temp__kept_2 = $4E
.label ptr__txt__curr = $4F                     // text being written
.label ptr__way_row = $51                       // row in the way map being made
.label ptr__map_row = $53                       // the same row in the map

// the music
.label temp__order_command = $02                // command read_order is doing
.label temp__note = $F7                         // note after the arpeggio
.label temp__step_lo = $F8                      // step of a sweep or the vibrato
.label temp__step_hi = $F9
.label temp__shift = $FA                        // depth of the vibrato
.label ptr__pattern = $FB                       // place in the pattern
.label ptr__order = $FD                         // place in the order list

.label data__font_copy = $0200                   // the first 64 letters of the ROM, 512 bytes; only at start-up

//----------------------------------------------------------------------------------------------------------------------
// The circle of light: first row and the row after the last, for each column of the playfield
//----------------------------------------------------------------------------------------------------------------------
// the lit rows, then the same for the dim and for the faint step of the edge around them
.label data__circle_top_list = $0200
.label data__circle_bottom_list = data__circle_top_list + 3*VISIBLE_COLUMNS
// what is not dark on screen A, then on screen B
.label data__dark_top_list = data__circle_bottom_list + 3*VISIBLE_COLUMNS
.label data__dark_bottom_list = data__dark_top_list + 2*VISIBLE_COLUMNS

//----------------------------------------------------------------------------------------------------------------------
// Entities: one byte for each, ENTITY_COUNT to a table
//----------------------------------------------------------------------------------------------------------------------
// place in the world: 1/256 pixels, pixels low and high
.label data__entity_x_fraction_list = VARIABLES
.label data__entity_x_lo_list = data__entity_x_fraction_list + ENTITY_COUNT
.label data__entity_x_hi_list = data__entity_x_lo_list + ENTITY_COUNT
.label data__entity_y_fraction_list = data__entity_x_hi_list + ENTITY_COUNT
.label data__entity_y_lo_list = data__entity_y_fraction_list + ENTITY_COUNT
.label data__entity_y_hi_list = data__entity_y_lo_list + ENTITY_COUNT
// speed in 1/256 pixels a frame, signed
.label data__entity_speed_x_lo_list = data__entity_y_hi_list + ENTITY_COUNT
.label data__entity_speed_x_hi_list = data__entity_speed_x_lo_list + ENTITY_COUNT
.label data__entity_speed_y_lo_list = data__entity_speed_x_hi_list + ENTITY_COUNT
.label data__entity_speed_y_hi_list = data__entity_speed_y_lo_list + ENTITY_COUNT
// KIND_ constant, 0 for a free place
.label data__entity_kind_list = data__entity_speed_y_hi_list + ENTITY_COUNT
// used by each kind in its own way
.label cnt__entity_time_list = data__entity_kind_list + ENTITY_COUNT
// 1 when it faces right
.label flag__is_entity_facing_right_list = cnt__entity_time_list + ENTITY_COUNT
// a dingo at its post, a splash instead of dust, the rescue chopper
.label state__entity_list = flag__is_entity_facing_right_list + ENTITY_COUNT
// frames of a detour that are left
.label cnt__entity_detour_list = state__entity_list + ENTITY_COUNT
// which way it went round something last time
.label flag__entity_detour_side_list = cnt__entity_detour_list + ENTITY_COUNT
// frames until it thinks again
.label cnt__entity_think_delay_list = flag__entity_detour_side_list + ENTITY_COUNT

//----------------------------------------------------------------------------------------------------------------------
// Slots: one byte for each, SLOT_COUNT to a table
//----------------------------------------------------------------------------------------------------------------------
// place on the screen as the VIC wants it
.label data__slot_x_lo_list = cnt__entity_think_delay_list + ENTITY_COUNT
.label data__slot_x_hi_list = data__slot_x_lo_list + SLOT_COUNT
.label data__slot_y_list = data__slot_x_hi_list + SLOT_COUNT
// picture number
.label data__slot_picture_list = data__slot_y_list + SLOT_COUNT
// color
.label data__slot_color_list = data__slot_picture_list + SLOT_COUNT
// 1 for multicolor
.label flag__is_slot_multicolor_list = data__slot_color_list + SLOT_COUNT
// slots from the top of the screen to the bottom
.label idx__slot_order_list = flag__is_slot_multicolor_list + SLOT_COUNT

//----------------------------------------------------------------------------------------------------------------------
// The two sprite lists, 32 places apart: one is shown while the other is being made
//----------------------------------------------------------------------------------------------------------------------
.label data__queue_x_lo_list = SPRITE_LISTS
.label data__queue_x_hi_list = SPRITE_LISTS + $040
.label data__queue_y_list = SPRITE_LISTS + $080
.label data__queue_picture_list = SPRITE_LISTS + $0C0
.label data__queue_color_list = SPRITE_LISTS + $100
.label flag__is_queue_multicolor_list = SPRITE_LISTS + $140
