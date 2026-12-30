import crafttweaker.neoforge.api.event.interact.RightClickBlockEvent;
import crafttweaker.neoforge.api.event.interact.RightClickItemEvent;
import crafttweaker.neoforge.api.event.entity.living.effect.MobEffectAddedEvent;
import crafttweaker.neoforge.api.event.tick.PlayerTickPostEvent;
import crafttweaker.api.entity.LivingEntity;
import crafttweaker.api.entity.effect.MobEffectInstance;
import stdlib.List;

val drinkWindow = {} as long[string];

public function isTargetMod(namespace as string) as bool {
    return namespace == "vinery" || namespace == "herbalbrews";
}

public function isCombatEffect(effectId as string) as bool {
    return
        effectId == "minecraft:resistance" ||
        effectId == "minecraft:regeneration" ||
        effectId == "minecraft:strength" ||
        effectId == "minecraft:absorption" ||
        effectId == "minecraft:health_boost" ||
        effectId == "vinery:armor_effect" ||
        effectId == "vinery:damage_effect" ||
        effectId == "vinery:health_effect" ||
        effectId == "vinery:jellie" ||
        effectId == "vinery:frosty_armor" ||
        effectId == "herbalbrews:tough" ||
        effectId == "herbalbrews:feral" ||
        effectId == "herbalbrews:balanced" ||
        effectId == "herbalbrews:lifeleech";
}

public function nerfEntityEffects(entity as LivingEntity) as void {
    val effectsToReplace = new List<MobEffectInstance>();

    for effect in entity.activeEffects {
        val effectType = effect.effect;
        val effectId = effectType.registryName.toString();
        val isCombat = isCombatEffect(effectId);

        if (effect.duration > 1 && (effectType.isBeneficial() || isCombat)) {
            var allowedAmplifier = 1;
            var maxDuration = 3600;

            if (isCombat) {
                allowedAmplifier = 0;
                maxDuration = 1200;
            }

            if (effect.duration > maxDuration || effect.amplifier > allowedAmplifier) {
                val newDuration = effect.duration > maxDuration ? maxDuration : effect.duration;
                val newAmplifier = effect.amplifier > allowedAmplifier ? allowedAmplifier : effect.amplifier;
                effectsToReplace.add(MobEffectInstance.of(effectType, newDuration, newAmplifier));
            }
        }
    }

    for nerfedEffect in effectsToReplace {
        entity.removeEffect(nerfedEffect.effect);
        entity.addEffect(nerfedEffect);
    }
}

events.register<RightClickItemEvent>((event) => {
    val player = event.entity;
    if (player.level.isClientSide) {
        return;
    }

    if (isTargetMod(event.itemStack.registryName.namespace)) {
        drinkWindow[player.uuid.toString()] = player.level.gameTime + 40;
    }
});

events.register<RightClickBlockEvent>((event) => {
    val player = event.entity;
    if (player.level.isClientSide) {
        return;
    }

    val blockMod = player.level.getBlockState(event.blockPos).block.registryName.namespace;
    val handMod = event.itemStack.registryName.namespace;

    if (isTargetMod(blockMod) || isTargetMod(handMod)) {
        drinkWindow[player.uuid.toString()] = player.level.gameTime + 5;
    }
});

events.register<MobEffectAddedEvent>((event) => {
    val entity = event.entity;
    if (entity.level.isClientSide) {
        return;
    }

    val effectMod = event.effectInstance.effect.registryName.namespace;
    if (isTargetMod(effectMod)) {
        drinkWindow[entity.uuid.toString()] = entity.level.gameTime + 2;
    }
});

events.register<PlayerTickPostEvent>((event) => {
    val player = event.entity;
    if (player.level.isClientSide) {
        return;
    }

    val uuid = player.uuid.toString();
    if (uuid in drinkWindow && player.level.gameTime <= drinkWindow[uuid]) {
        nerfEntityEffects(player);
    }
});
