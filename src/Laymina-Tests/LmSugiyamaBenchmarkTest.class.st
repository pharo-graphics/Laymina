"
I check that an `LmSugiyamaBenchmark` builds the random graph it describes, the same for the same seed, and times every phase of the layered layout; I use small graphs, the benchmark itself is run by hand.
"
Class {
	#name : 'LmSugiyamaBenchmarkTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmSugiyamaBenchmarkTest >> edgePairsOf: aGraph [

	^ aGraph edges collect: [ :each | each source model -> each target model ] as: Array
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testAnotherSeedGivesAnotherGraph [

	self
		deny: (self edgePairsOf: (LmSugiyamaBenchmark nodes: 50 edges: 120 seed: 7) graph)
		equals: (self edgePairsOf: (LmSugiyamaBenchmark nodes: 50 edges: 120 seed: 8) graph)
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testBenchmarkUsesTheLayoutGiven [

	| benchmark |
	benchmark := LmSugiyamaBenchmark nodes: 30 edges: 60 seed: 7.
	benchmark layout: LmSugiyamaLayout instanceVersion1Phases.
	self assert: benchmark layout crossingReduction equals: #barycenter.
	self assert: (benchmark phaseTimes includesKey: #total)
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testGraphHasNoParallelEdges [

	| pairs |
	pairs := self edgePairsOf: (LmSugiyamaBenchmark nodes: 20 edges: 150 seed: 7) graph.
	self
		assert: (pairs
			 collect: [ :each |
				 {
					 each key.
					 each value } asSet ]
			 as: Set) size
		equals: pairs size
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testGraphHasTheNodesAndEdgesAsked [

	| graph |
	graph := (LmSugiyamaBenchmark nodes: 50 edges: 120 seed: 7) graph.
	self assert: graph nodes size equals: 50.
	self assert: graph edges size equals: 120.
	self assert: (graph edges allSatisfy: [ :each | each source ~~ each target ])
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testPhaseTimesCoverEveryPhase [

	| times |
	times := (LmSugiyamaBenchmark nodes: 30 edges: 60 seed: 7) phaseTimes.
	self assert: times keys asArray equals: #( #cycleRemoval #layering #dummies #crossingReduction #coordinateAssignment
	   #total ).
	self assert: (times values allSatisfy: [ :each | each >= 0 ])
]

{ #category : 'tests' }
LmSugiyamaBenchmarkTest >> testSameSeedGivesTheSameGraph [

	self
		assert: (self edgePairsOf: (LmSugiyamaBenchmark nodes: 50 edges: 120 seed: 7) graph)
		equals: (self edgePairsOf: (LmSugiyamaBenchmark nodes: 50 edges: 120 seed: 7) graph)
]
