// Create Event - obj_equipe
creatures = []
taille_max = 6

function ajout(creature) {
    if (array_length(creatures) < taille_max) {
        array_push(creatures, creature)
    } else {
        array_push(obj_pc.creatures, creature)
    }
}