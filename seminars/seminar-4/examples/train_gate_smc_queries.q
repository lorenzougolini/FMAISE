//This file was generated from (Academic) UPPAAL 5.0.0 (rev. 714BA9DB36F49691), 2023-06-21

/*
Trajectories of the clock values.
Right-click the query to inspect the plot.
*/
simulate [<=100] { Train(0).x, Train(1).x, Train(2).x, Train(3).x, Train(4).x, Train(5).x }

/*
Trajectory of the queue length in the Gate controller.
*/
simulate [<=100] { Gate.len }

/*
Trajectory of Train(0) location.
(right-click on the plot and disable Legend in the Show popup menu)
*/
simulate [<=100] { \
  Train(0).Safe+Train(0).Appr*2+Train(0).Stop*3+Train(0).Start*4+Train(0).Cross*5\
}

/*
Trajectory of train locations.
Expect a plot similar to a Gantt chart where locations are encoded as number values.
*/
simulate [<=100] { \
  Train(0).location+6*5, Train(1).location+6*4, Train(2).location+6*3,\
  Train(3).location+6*2, Train(4).location+6*1, Train(5).location\
}

/*
The expected maximum number of stopped\/waiting Trains.
The query estimates (1-\u03b1) confidence interval of \u03b5 width assuming t-distribution.
Expect ~4.55 trains on average. 
Note that the maximum length increases with longer traces.
*/
E[<=100; 2000](max: sum(i:id_t) Train(i).Stop)

/*
Probability of Train(0) arriving into crossing.
The query estimate (1-\u03b1) confidence interval of \u03b5 width.
Expect ~58.6%
*/
Pr[<=100](<> Train(0).Cross)

/*
Probability of Train(1) arriving into crossing.
Expect ~84.5%
*/
Pr[<=100](<> Train(1).Cross)

/*
Probability of Train(2) arriving into crossing.
Expect ~93.6%
*/
Pr[<=100](<> Train(2).Cross)

/*
Probability of Train(3) arriving into crossing.
Expect ~97.5%
*/
Pr[<=100](<> Train(3).Cross)

/*
Probability of Train(4) arriving into crossing.
Expect ~98.7%
*/
Pr[<=100](<> Train(4).Cross)

/*
Probability of Train(5) arriving into crossing.
Expect 99.5%
*/
Pr[<=100](<> Train(5).Cross)

/*
Probability of other trains waiting\/being stopped while Train(0) is in the crossing.
Expect ~39%
*/
Pr[<=100](<> Train(0).Cross and (forall (i : id_t) i != 0 imply Train(i).Stop))

/*
What is the probability of other trains waiting\/being stopped\/preempted when Train(1) is in the crossing.
Expect ~45.3%
*/
Pr[<=100](<> Train(1).Cross and (forall (i : id_t) i != 1 imply Train(i).Stop))\
			

/*
What is the probability of other trains waiting\/being stopped\/preempted when Train(2) is in the crossing.
Expect ~46.8%
*/
Pr[<=100](<> Train(2).Cross and (forall (i : id_t) i != 2 imply Train(i).Stop))

/*
What is the probability of other trains waiting\/being stopped\/preempted when Train(3) is in the crossing.
Expect ~46.3%
*/
Pr[<=100](<> Train(3).Cross and (forall (i : id_t) i != 3 imply Train(i).Stop))

/*
What is the probability of other trains waiting\/being stopped\/preempted when Train(4) is in the crossing.
Expect ~46.6%
*/
Pr[<=100](<> Train(4).Cross and (forall (i : id_t) i != 4 imply Train(i).Stop))

/*
What is the probability of other trains waiting\/being stopped\/preempted when Train(5) is in the crossing.
Expect ~46.2%
*/
Pr[<=100](<> Train(5).Cross and (forall (i : id_t) i != 5 imply Train(i).Stop))

/*
Compare probabilities of Train(1) stopping other trains and Train(5) stopping other trains.
The query uses u0 and u1 ratios as stopping criteria.
Expect the probability of Train(0) being smaller until 150, then larger until 580.

*/
Pr[<=600](<> Train(1).Cross and (forall (i : id_t) i != 1 imply Train(i).Stop)) >=\
Pr[<=600](<> Train(5).Cross and (forall (i : id_t) i != 5 imply Train(i).Stop))

/*
Is the probability of safe system run (without collisions) larger than 98%?
Expect that the probability is larger than 98%+\u03b4, where +\u03b4 is specified in the statistical parameters.
*/
Pr[#<=1000]([] forall (i : id_t) forall (j : id_t) Train(i).Cross && Train(j).Cross imply i == j) >= 0.98

/*
===== Validation Properties:
*/
//NO_QUERY

/*
Gate can receive (and store in queue) msg's from approaching trains.
*/
E<> Gate.Occ

/*
Train 0 can reach crossing.
*/
E<> Train(0).Cross

/*
Train 1 can reach crossing.
*/
E<> Train(1).Cross	

/*
Train 0 can be crossing bridge while Train 1 is waiting to cross.
*/
E<> Train(0).Cross and Train(1).Stop

/*
Train 0 can cross bridge while the other trains are waiting to cross.
*/
E<> Train(0).Cross and (forall (i : id_t) i != 0 imply Train(i).Stop)

/*
===== Safety Properties:
*/
//NO_QUERY

/*
There is never more than one train crossing the bridge (at
any time instance).
*/
A[] forall (i : id_t) forall (j : id_t) Train(i).Cross && Train(j).Cross imply i == j

/*
There can never be N elements in the queue (thus the array will not overflow).
*/
A[] Gate.list[N] == 0

/*
===== Liveness Properties:
*/
//NO_QUERY

/*
Whenever a train approaches the bridge, it will eventually cross.
*/
Train(0).Appr --> Train(0).Cross

/*

*/
Train(1).Appr --> Train(1).Cross

/*

*/
Train(2).Appr --> Train(2).Cross

/*

*/
Train(3).Appr --> Train(3).Cross

/*

*/
Train(4).Appr --> Train(4).Cross

/*

*/
Train(5).Appr --> Train(5).Cross
