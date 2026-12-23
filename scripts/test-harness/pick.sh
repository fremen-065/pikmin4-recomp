# pick.sh log t0 t1 every -> files
awk -v a=$2 -v b=$3 -v e=$4 '/watch:/ {t=substr($0,2,8)+0; if(t>=a && t<=b && t>=n){ match($0,/f[0-9]+/); print "watch/" substr($0,RSTART,RLENGTH) ".ppm"; n=t+e }}' $1
