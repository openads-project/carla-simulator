// Copyright (c) 2026 Computer Vision Center (CVC) at the Universitat Autonoma
// de Barcelona (UAB).
//
// This work is licensed under the terms of the MIT license.
// For a copy, see <https://opensource.org/licenses/MIT>.

#include "TrafficSignBase.h"
#include "Carla.h"
#include "SignComponent.h"

ATrafficSignBase::ATrafficSignBase(const FObjectInitializer &ObjectInitializer)
  : Super(ObjectInitializer) {
  PrimaryActorTick.bCanEverTick = false;

  RootComponent =
      ObjectInitializer.CreateDefaultSubobject<USceneComponent>(this, TEXT("SceneRootComponent"));
  RootComponent->SetMobility(EComponentMobility::Static);
}

TArray<UBoxComponent*> ATrafficSignBase::GetTriggerVolumes() const
{
  TArray<USignComponent*> Components;
  GetComponents<USignComponent>(Components, false);
  // A blueprint may carry a sign component of its own besides the one
  // ATrafficLightManager adds from the OpenDRIVE signal (BP_Stop02 does).
  // Take the first component that generated trigger volumes, not just the first one.
  for (USignComponent* SignComponent : Components)
  {
    TArray<UBoxComponent*> TriggerVolumes = SignComponent->GetEffectTriggerVolume();
    if (TriggerVolumes.Num())
    {
      return TriggerVolumes;
    }
  }
  if (Components.Num())
  {
    return Components[0]->GetEffectTriggerVolume();
  }
  else
  {
    TArray<UBoxComponent*> TriggerVolumes;
    TriggerVolumes.Add(GetTriggerVolume());
    return TriggerVolumes;
  }
}
