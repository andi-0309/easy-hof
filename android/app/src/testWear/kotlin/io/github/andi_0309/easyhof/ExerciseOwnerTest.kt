package io.github.andi_0309.easyhof

import androidx.health.services.client.data.ExerciseTrackedStatus
import org.junit.Assert.assertEquals
import org.junit.Test

class ExerciseOwnerTest {
    @Test fun statusMappingMatchesTheInstalledHealthServicesSdk() {
        // Check the numeric contract against the bundled version on upgrades.
        assertEquals(ExerciseOwner.OTHER, ExerciseOwner.fromStatus(ExerciseTrackedStatus.OTHER_APP_IN_PROGRESS))
        assertEquals(ExerciseOwner.EASY_HOF, ExerciseOwner.fromStatus(ExerciseTrackedStatus.OWNED_EXERCISE_IN_PROGRESS))
        assertEquals(ExerciseOwner.NONE, ExerciseOwner.fromStatus(ExerciseTrackedStatus.NO_EXERCISE_IN_PROGRESS))
    }

    @Test fun unknownOwnerIsNeverTreatedAsAvailable() {
        for (status in listOf(-1, 0, 4, Int.MAX_VALUE)) {
            assertEquals(ExerciseOwner.UNKNOWN, ExerciseOwner.fromStatus(status))
        }
    }
}
