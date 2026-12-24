Extension { #name : 'SequenceableCollection' }

{ #category : '*Interleavings' }
SequenceableCollection >> inParallel [
	"For a collection of blocks. Evaluate each of them in a process of its own, wait until all are over, and answer their results in the same order"

	"{ [ 3 + 4 ]. [ 5 factorial ] } inParallel >>> #( 7 120 )"

	| results done |
	results := Array new: self size.
	done := Semaphore new.
	self withIndexDo: [ :block :index | [ [ results at: index put: block value ] ensure: [ done signal ] ] fork ].
	self size timesRepeat: [ done wait ].
	^ results
]
