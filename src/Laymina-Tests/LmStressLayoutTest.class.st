Class {
	#name : 'LmStressLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmStressLayoutTest >> centerOf: aModel in: aResult [

	^ (aResult boundsOfModel: aModel) floatCenter
]

{ #category : 'private' }
LmStressLayoutTest >> chainGraph: aCount [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	1 to: aCount - 1 do: [ :each | graph addEdgeFromModel: each toModel: each + 1 ].
	^ graph
]

{ #category : 'tests' }
LmStressLayoutTest >> testChainIsLaidOutStraight [

	| graph result step ends |
	graph := self chainGraph: 6.
	graph layout: LmStressLayout new.
	result := graph computeLayout.
	step := (self centerOf: 1 in: result) distanceTo: (self centerOf: 2 in: result).
	ends := (self centerOf: 1 in: result) distanceTo: (self centerOf: 6 in: result).
	self assert: (ends / (5 * step) between: 0.95 and: 1.05)
]

{ #category : 'tests' }
LmStressLayoutTest >> testComponentsArePackedApart [

	| graph result |
	graph := self chainGraph: 3.
	graph addNode: #x extent: 10 @ 10.
	graph addNode: #y extent: 10 @ 10.
	graph addEdgeFromModel: #x toModel: #y.
	graph layout: LmStressLayout new.
	result := graph computeLayout.
	self assert: ((1 to: 3) allSatisfy: [ :each | (result boundsOfModel: each) right <= (result boundsOfModel: #x) left ])
]

{ #category : 'tests' }
LmStressLayoutTest >> testIterationsLowerTheStress [

	| graph level run before |
	graph := self chainGraph: 10.
	graph addEdgeFromModel: 1 toModel: 10.
	level := LmLevel childrenOf: graph.
	run := LmStressLayout new runOn: level.
	before := run stress.
	run run.
	self assert: run stress < (before / 10)
]

{ #category : 'tests' }
LmStressLayoutTest >> testNeighborsAreAtTheIdealDistance [

	| graph result ideal |
	graph := self chainGraph: 6.
	graph layout: LmStressLayout new.
	result := graph computeLayout.
	ideal := 40 + (10 @ 10) r.
	1 to: 5 do: [ :each |
		self assert: (((self centerOf: each in: result) distanceTo: (self centerOf: each + 1 in: result)) / ideal between: 0.9 and: 1.1) ]
]

{ #category : 'tests' }
LmStressLayoutTest >> testRunStopsWhenTheStressNoLongerChanges [

	| level run |
	level := LmLevel childrenOf: (self chainGraph: 4).
	run := (LmStressLayout new
		        iterations: 1000;
		        yourself) runOn: level.
	run run.
	self assert: run iterationCount < 1000
]

{ #category : 'tests' }
LmStressLayoutTest >> testSameGraphGivesTheSameLayout [

	| graph |
	graph := self chainGraph: 8.
	graph addEdgeFromModel: 1 toModel: 5.
	graph layout: LmStressLayout new.
	self assert: (graph computeLayout boundsOfModel: 3) equals: (graph computeLayout boundsOfModel: 3)
]
