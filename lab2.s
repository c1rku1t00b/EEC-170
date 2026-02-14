
.data

msgk1: .asciiz "====================== k="
msgk2: .asciiz " ======================\n"
msga: .asciiz "A = [ "
msgb: .asciiz "B = [ "
msgc: .asciiz "C = [ "
msgn: .asciiz "]\n"

k: .word 4
A: .word 4, 9, 33, 33
B:  .word 112, 52, 1, 2
    .word 62, -6, 25, 2
    .word 6, 62, 8, 2
    .word 6, 4, 47, -3

C: .word 0, 0, 0, 0                    # Same as A space for vector matrix mult

.text                           # what does this mean?
.globl main                     # what does this mean?


main:

la x2, A        # Load matrix addresses into registers
la x3, B
la x4, C
lw s10, k

jal mvmult
jal print

li a0, 10           # system exit! Don't fall into print function
ecall

##################################################



mvmult:

li t0, 0            # j=0

j_loop:
    li t1, 0        # i=0, DOT PROD index      Reset for each dot operation!
    li t2, 0        # SUM=0                    Reset for each dot operation!

dot_loop:
    ##### Load A[i] using proper index #####
    slli t3, t1, 2                  # t3 = i*4 (4 bytes per word)
    add t4, x2, t3                  # t4 = &A[i]
    lw t5, 0(t4)                    # t5 = A[i]

    ##### Load B[i][J] using proper index #####
    mul x10, t1, s10                  # x10 = i * k
    add x10, x10, t0                  # x10 = i * k + j - Row major index formula
    slli x10, x10, 2                  # row major index * 4 for byte length (handling words)
    add x11, x3, x10                  # x11 = &B[i][j]; Add index to beginning of address
    lw x12, 0(x11)                    # x12 = B[i][j]

    ##### sum handling #####
    mul x13, t5, x12                # x13 = A[i] * B[i][j] Rewrites product each time
    add t2, t2, x13                 # Add each dot product element on each row iteration
    
    addi t1, t1, 1                  # i++ (down 1 row)
    blt t1, s10, dot_loop           # When last column is done, stop looping and continue

    ##### store C[j] = sum #####
    slli t3, t0, 2                  # shift left one word..?
    add t4, x4, t3                  # t4 = running sum
    sw t2, 0(t4)                    # C[j] = t4 plausibly

    addi t0, t0, 1                  # j++
    blt t0, s10, j_loop
    jr x1

############################

print:
mv s11, x1      # save return address to main, youll need it after all the nested jumps
li t0, 0        # j=0 for the print loop

##### Print K #####
li a0, 4            # syscall print asciiz?
la a1, msgk1
ecall

lw t6, k
li a0, 1            # print int
mv a1, t6           # COPY address dont load address
ecall

li a0, 4            # syscall print asciiz
la a1, msgk2
ecall

li a0, 11           # print char
li a1, 10           # newline
ecall

##### Print A #####
li a0, 4            # print asciiz
la a1, msga
ecall

mv a1, x2           # base = A
lw a2, k
jal print_vec

li a0, 4            # print asciiz
la a1, msgn         # print newline
ecall

##### Print B #####
li a0, 4            # print asciiz
la a1, msgb
ecall

lw s0, k            # use S registers to be able to pass values to print subroutines
mv s1, x3           # load base B into s1
li s2, 0            # row counter

print_rows:
    mv a1, s1       # argument registers needed for jal
    mv a2, s0
    jal print_vec

    slli t0, s0, 2                  # row stride = k*4
    add s1, s1, t0                  # move to next row

    addi s2, s2, 1                  # i++(?)
    blt s2, s0, print_rows          # keep printing rows till its done

li a0, 4                            # print asciiz
la a1, msgn                         # print newline
ecall

##### Print C #####
li a0, 4            # print asciiz
la a1, msgc
ecall

mv a1, x4           # use function argument for base of c to be passed cant be clobbered by using registers
lw a2, k
jal print_vec

la a1, msgn         # print newline
li a0, 4            # print asciiz
ecall

jr s11              # return to specially stored main address

print_vec:
    mv t4, a1       # copy base pointers into t4, a1 will be used for print and itll be lost
    mv t5, a2       # similarly, copy k
    li t0, 0        # initialize the position index j(?)

pv_loop:                    # loops through the whole vector
    bge t0, t5, pv_done     # exit condition

    slli t1, t0, 2          # t1 = j*4
    add t2, t4, t1          # t2 = j*4 + base
    lw t3, 0(t2)            # t3 = vector[base+4j]

    li a0, 1                # print int
    mv a1, t3               # copy vector position value into function call argument
    ecall

    li a0, 11               #char
    li a1, 32               #space
    ecall

    addi t0, t0, 1          # j++?
    j pv_loop

pv_done:
    jr x1                   # return to where print_vec was called

