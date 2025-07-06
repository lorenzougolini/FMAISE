//This file was generated from (Academic) UPPAAL 5.0.0 (rev. 714BA9DB36F49691), 2023-06-21

/*
\/\/ System behavior without strategies
*/
//NO_QUERY

/*
Simulate train behaviour
*/
simulate [<=200] {\
  Train(0).Safe + 2*Train(0).Appr + 3*Train(0).Stop + 4*Train(0).Start + 5*Train(0).Cross,\
  5+Train(1).Safe + 2*Train(1).Appr + 3*Train(1).Stop + 4*Train(1).Start + 5*Train(1).Cross,\
  10+Train(2).Safe + 2*Train(2).Appr + 3*Train(2).Stop + 4*Train(2).Start + 5*Train(2).Cross,\
  15+Train(3).Safe + 2*Train(3).Appr + 3*Train(3).Stop + 4*Train(3).Start + 5*Train(3).Cross\
}

/*
estimate total Waiting Time for Train(0)
*/
E[<=200; 500] (max: Train(0).z)

/*

*/
//NO_QUERY

/*
\/\/ LEARN Fast Controller for Train(0)
*/
//NO_QUERY

/*
minimize expected Total Waiting Time for Train(0)
this is a learning (optimization) query
not suitable for symbolic state-space exploration: not guaranteed to maintain the strict properties required for symbolic analysis
*/
strategy GoFast = minE(Train(0).z) [<=200]: <> time>=200

/*
Estimate total Waiting Time of Train(0) using GoFast
*/
E[<=200; 500] (max: Train(0).z) under GoFast

/*

*/
//NO_QUERY

/*
\/\/ SAFETY of the original system with non-deterministic gate
*/
//NO_QUERY

/*
Mutual exclusion property
*/
A[] forall(i:id_t) forall(j:id_t) Train(i).Cross && Train(j).Cross imply i == j

/*
Mark the collisions
*/
simulate [<=200] {\
  Train(0).Safe + 2*Train(0).Appr + 3*Train(0).Stop + 4*Train(0).Start + 5*Train(0).Cross,\
  5+Train(1).Safe + 2*Train(1).Appr + 3*Train(1).Stop + 4*Train(1).Start + 5*Train(1).Cross,\
  10+Train(2).Safe + 2*Train(2).Appr + 3*Train(2).Stop + 4*Train(2).Start + 5*Train(2).Cross,\
  15+Train(3).Safe + 2*Train(3).Appr + 3*Train(3).Stop + 4*Train(3).Start + 5*Train(3).Cross,\
  21*exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j)\
}

/*
Estimate probability of violating mutual exclusion property.
Also avg time units to happen.
*/
Pr[<=1000] (<> exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j))

/*

*/
A[] !deadlock

/*
System may starve if all trains are stopped.

*/
E<> !forall (i:id_t) Train(i).Stop

/*
Eventually all trains will be stopped and the system will starve.
Also avg time units to happen.
*/
Pr[<=10000] (<> forall (i:id_t) Train(i).Stop)

/*

*/
//NO_QUERY

/*
\/\/ Safety Controller
*/
//NO_QUERY

/*
Synthesize SAFE strategy to ensure MUTEX.
Find a strategy for the controllable actions such that the TCTL property is always satisfied
The resulting strategy can be used in symbolic (E<>, A[] etc), SMC, TIGA and learning queries.
*/
strategy GoSafe = control: A[] forall(i:id_t) forall(j:id_t) Train(i).Cross && Train(j).Cross imply i == j

/*
Validate MUTEX
*/
A[] forall(i:id_t) forall(j:id_t) Train(i).Cross && Train(j).Cross imply i == j under GoSafe  

/*
Check for LIVELOCK: system may starve when all trains are stopped.
*/
A[] !forall (i:id_t) Train(i).Stop under GoSafe

/*

*/
A[] !deadlock under GoSafe

/*

*/
//NO_QUERY

/*
Safe strategy to ensure MUTEX and avoid STARVATION

*/
strategy GoSafeLive = control: A[] (forall(i:id_t) forall(j:id_t) Train(i).Cross && Train(j).Cross imply i == j) && !forall(i:id_t) Train(i).Stop

/*
Validate MUTEX property
*/
A[] forall(i:id_t) forall(j:id_t) Train(i).Cross && Train(j).Cross imply i == j under GoSafeLive

/*
Check for LIVELOCK
*/
A[] !forall(i:id_t) Train(i).Stop under GoSafeLive

/*
Check for LIVELOCK
*/
A[] !deadlock under GoSafeLive

/*
Simulate the state of all Trains using Safe strategy.
No collisions.
*/
simulate [<=200] {\
  Train(0).Safe + 2*Train(0).Appr + 3*Train(0).Stop + 4*Train(0).Start + 5*Train(0).Cross,\
  5+Train(1).Safe + 2*Train(1).Appr + 3*Train(1).Stop + 4*Train(1).Start + 5*Train(1).Cross,\
  10+Train(2).Safe + 2*Train(2).Appr + 3*Train(2).Stop + 4*Train(2).Start + 5*Train(2).Cross,\
  15+Train(3).Safe + 2*Train(3).Appr + 3*Train(3).Stop + 4*Train(3).Start + 5*Train(3).Cross,\
  21*exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j)\
} under GoSafeLive

/*
Probability of violating MUTEX under Safe
*/
Pr[<=200] (<> exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j)) under GoSafeLive

/*

*/
//NO_QUERY

/*

*/
// Learning Fast and Safe Controller

/*
Estimate the total Waiting Time of Train(0) under Safe
*/
E[<=200; 500] (max: Train(0).z) under GoSafeLive

/*
LEARN SUB-STRATEGY of Safe that minimizes expected time until Train(0) is in Cross
optimization of the control strategy
*/
strategy GoSafeFast = minE(Train(0).z) [<=200]: <> time>=200 under GoSafeLive

/*
Simulate under GoFastSafe and display trajectory with no collisions
*/
simulate [<=200] {\
  Train(0).Safe + 2*Train(0).Appr + 3*Train(0).Stop + 4*Train(0).Start + 5*Train(0).Cross,\
  5+Train(1).Safe + 2*Train(1).Appr + 3*Train(1).Stop + 4*Train(1).Start + 5*Train(1).Cross,\
  10+Train(2).Safe + 2*Train(2).Appr + 3*Train(2).Stop + 4*Train(2).Start + 5*Train(2).Cross,\
  15+Train(3).Safe + 2*Train(3).Appr + 3*Train(3).Stop + 4*Train(3).Start + 5*Train(3).Cross,\
  21*exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j)\
} under GoSafeFast

/*
Probability of violating MUTEX under GoFastSafe
*/
Pr[<=1000] (<> exists(i:id_t) exists(j:id_t) Train(i).Cross && Train(j).Cross and (i != j)) under GoSafeFast

/*
Estimate total Waiting Time of Train(0) under GoFastSafe.
*/
E[<=200; 500] (max: Train(0).z) under GoSafeFast
