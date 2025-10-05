//This file was generated from (Academic) UPPAAL 5.0.0 (rev. 714BA9DB36F49691), 2023-06-21

/*

*/
E<> scheduler.END

/*

*/
A<> (scheduler.Working imply (forall (i : id_p) !ready[i]))

/*

*/
Pr[<=50](<> scheduler.END)

/*

*/
E[<=50; 10](min: tracker.min_time)

/*

*/
E[<=50; 10] (max: tracker.max_time)

/*

*/
simulate [<=50; 1000] { tracker.min_time, tracker.max_time }

/*

*/
simulate [<=50; 1000] { steps }

/*

*/
simulate [<=50; 10] { (sum(i:id_p) energy[i])/1000 }

/*

*/
E[<=100; 10](max: (sum(i:id_p) energy[i])/1000)

/*

*/
Pr[<=30] (<>p1.Failed)

/*

*/
Pr[<=30] (<>p2.Failed)

/*

*/
Pr[<=30] (<>p3.Failed)

/*

*/
simulate [<=30; 10] { \
  p1.Failed+p2.Failed*2+p3.Failed*3\
}

/*

*/
simulate [<=30] { \
  p1.location+6*2, p2.location+6*1, p3.location+6*0\
}

/*

*/
simulate [<=30;1] { \
  tasks[0]+6*5, tasks[1]+6*4, tasks[2]+6*3,\
  tasks[3]+6*2, tasks[4]+6*1, tasks[5]\
}
