use bevy::app::ScheduleRunnerPlugin;
use bevy::input::ButtonInput;
use bevy::input::keyboard::Key;
use bevy::prelude::*;
use bevy::winit::{EventLoopProxyWrapper, WinitSettings, WinitUserEvent};
use std::io::BufRead;
use std::sync::Mutex;
use std::sync::mpsc::{Receiver, channel};
use std::time::Duration;

const SPEED: f32 = 320.0;
const HALF_W: f32 = 620.0;
const HALF_H: f32 = 340.0;
const PLAYER_START: Vec3 = Vec3::new(0.0, -250.0, 2.0);
const COIN_POSITIONS: [Vec2; 5] = [
    Vec2::new(-400.0, -150.0),
    Vec2::new(0.0, 200.0),
    Vec2::new(400.0, -100.0),
    Vec2::new(-200.0, 150.0),
    Vec2::new(300.0, 150.0),
];

#[derive(Component)]
struct Player;

#[derive(Component)]
struct Coin;

#[derive(Component)]
struct Scoreboard;

#[derive(Resource, Default)]
struct GameState {
    score: u32,
    won: bool,
}

#[derive(Resource, Default)]
struct AgentInput {
    dir: Vec2,
    restart: bool,
    quit: bool,
}

#[derive(Resource)]
struct AgentRx(Mutex<Receiver<String>>);

fn main() {
    let headless = std::env::args().any(|arg| arg == "--headless");
    let mut app = App::new();
    if headless {
        app.add_plugins(
            MinimalPlugins.set(ScheduleRunnerPlugin::run_loop(Duration::from_millis(16))),
        );
    } else {
        app.add_plugins(DefaultPlugins.set(WindowPlugin {
            primary_window: Some(Window {
                title: "bevy-hello".into(),
                resolution: (1280, 720).into(),
                ..default()
            }),
            ..default()
        }))
        .insert_resource(WinitSettings::continuous());
    }
    app.insert_resource(ClearColor(Color::srgb(0.05, 0.05, 0.08)))
        .init_resource::<ButtonInput<Key>>()
        .init_resource::<GameState>()
        .init_resource::<AgentInput>()
        .insert_resource(AgentRx(Mutex::new(spawn_agent_reader())))
        .add_systems(Startup, setup)
        .add_systems(
            Update,
            (agent_commands, player_movement, collect_coins, restart_game).chain(),
        )
        .run();
}

fn spawn_agent_reader() -> Receiver<String> {
    let (tx, rx) = channel();
    std::thread::spawn(move || {
        for line in std::io::stdin().lock().lines() {
            match line {
                Ok(line) => {
                    if tx.send(line).is_err() {
                        break;
                    }
                }
                Err(_) => break,
            }
        }
    });
    rx
}

fn setup(mut commands: Commands, proxy: Option<Res<EventLoopProxyWrapper>>) {
    if let Some(proxy) = proxy {
        let proxy = (**proxy).clone();
        std::thread::spawn(move || {
            loop {
                if proxy.send_event(WinitUserEvent::WakeUp).is_err() {
                    break;
                }
                std::thread::sleep(Duration::from_millis(16));
            }
        });
    }
    commands.spawn(Camera2d);
    commands.spawn((
        Sprite::from_color(Color::srgb(0.2, 0.9, 0.4), Vec2::splat(40.)),
        Transform::from_translation(PLAYER_START),
        Player,
    ));
    for pos in COIN_POSITIONS {
        commands.spawn((
            Sprite::from_color(Color::srgb(1.0, 0.85, 0.1), Vec2::splat(24.)),
            Transform::from_translation(pos.extend(1.0)),
            Coin,
        ));
    }
    commands.spawn((
        Text::new(scoreboard_text(&GameState::default())),
        TextFont {
            font_size: FontSize::Px(22.0),
            ..default()
        },
        TextColor(Color::WHITE),
        Node {
            position_type: PositionType::Absolute,
            top: Val::Px(12.0),
            left: Val::Px(12.0),
            ..default()
        },
        Scoreboard,
    ));
    println!("bevy-hello: WASD/arrows move, R restarts, Esc quits");
    println!("agents: stdin lines up|down|left|right|stop|restart|quit");
}

fn scoreboard_text(game: &GameState) -> String {
    let mut text = format!(
        "Coins: {}/{}  (WASD/arrows or stdin: up down left right stop restart quit)",
        game.score,
        COIN_POSITIONS.len()
    );
    if game.won {
        text.push_str("\nYOU WIN - restart to play again");
    }
    text
}

fn agent_commands(rx: Res<AgentRx>, mut input: ResMut<AgentInput>) {
    let rx = rx.0.lock().unwrap();
    while let Ok(line) = rx.try_recv() {
        match line.trim().to_ascii_lowercase().as_str() {
            "up" => input.dir = Vec2::Y,
            "down" => input.dir = -Vec2::Y,
            "left" => input.dir = -Vec2::X,
            "right" => input.dir = Vec2::X,
            "stop" => input.dir = Vec2::ZERO,
            "restart" => input.restart = true,
            "quit" => input.quit = true,
            _ => {}
        }
    }
}

fn player_movement(
    keys: Res<ButtonInput<Key>>,
    time: Res<Time>,
    agent: Res<AgentInput>,
    mut players: Query<&mut Transform, With<Player>>,
) {
    if keys.just_pressed(Key::Escape) || agent.quit {
        std::process::exit(0);
    }
    let mut dir = agent.dir;
    if keys.pressed(Key::ArrowLeft) || keys.pressed(Key::Character("a".into())) {
        dir.x -= 1.0;
    }
    if keys.pressed(Key::ArrowRight) || keys.pressed(Key::Character("d".into())) {
        dir.x += 1.0;
    }
    if keys.pressed(Key::ArrowUp) || keys.pressed(Key::Character("w".into())) {
        dir.y += 1.0;
    }
    if keys.pressed(Key::ArrowDown) || keys.pressed(Key::Character("s".into())) {
        dir.y -= 1.0;
    }
    if dir != Vec2::ZERO {
        dir = dir.normalize();
    }
    let delta = (dir * SPEED * time.delta_secs()).clamp_length_max(30.0);
    for mut transform in &mut players {
        transform.translation.x = (transform.translation.x + delta.x).clamp(-HALF_W, HALF_W);
        transform.translation.y = (transform.translation.y + delta.y).clamp(-HALF_H, HALF_H);
    }
}

fn collect_coins(
    mut commands: Commands,
    players: Query<&Transform, With<Player>>,
    coins: Query<(Entity, &Transform), With<Coin>>,
    mut game: ResMut<GameState>,
    mut text: Query<&mut Text, With<Scoreboard>>,
) {
    let Ok(player) = players.single() else {
        return;
    };
    let player_pos = player.translation.truncate();
    let score_before = game.score;
    for (entity, coin) in &coins {
        if player_pos.distance(coin.translation.truncate()) < 30.0 {
            commands.entity(entity).despawn();
            game.score += 1;
            game.won = game.score as usize == COIN_POSITIONS.len();
        }
    }
    if game.score != score_before {
        println!("coins: {}/{}", game.score, COIN_POSITIONS.len());
    }
    for mut text in &mut text {
        text.0 = scoreboard_text(&game);
    }
}

fn restart_game(
    keys: Res<ButtonInput<Key>>,
    mut agent: ResMut<AgentInput>,
    mut game: ResMut<GameState>,
    mut commands: Commands,
    mut players: Query<&mut Transform, With<Player>>,
    coins: Query<Entity, With<Coin>>,
) {
    let restart = agent.restart || keys.just_pressed(Key::Character("r".into()));
    agent.restart = false;
    if !restart {
        return;
    }
    game.score = 0;
    game.won = false;
    for entity in &coins {
        commands.entity(entity).despawn();
    }
    for pos in COIN_POSITIONS {
        commands.spawn((
            Sprite::from_color(Color::srgb(1.0, 0.85, 0.1), Vec2::splat(24.)),
            Transform::from_translation(pos.extend(1.0)),
            Coin,
        ));
    }
    for mut transform in &mut players {
        transform.translation = PLAYER_START;
    }
}
