Class {
	#name : 'LmAutomaticLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Advisor-Tests',
	#package : 'Laymina-Advisor-Tests'
}

{ #category : 'private' }
LmAutomaticLayoutTest >> choiceFor: aCount edges: aCollection [

	^ LmAutomaticLayout new choiceFor: (self levelOf: aCount edges: aCollection)
]

{ #category : 'private' }
LmAutomaticLayoutTest >> levelOf: aCount edges: aCollection [
	"Answer the level of the numbers 1 to aCount, 10 @ 10 each, with an edge for each pair of aCollection."

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	aCollection do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ LmLevel childrenOf: graph
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testBushyTreeGoesInBalloons [

	| edges |
	edges := #( #( 1 2 ) #( 1 3 ) ) , ((4 to: 12) collect: [ :each |
		          {
			          2.
			          each } ]) , ((13 to: 21) collect: [ :each |
			          {
				          3.
				          each } ]).
	self assert: (self choiceFor: 21 edges: edges) equals: #balloonTree
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testChoiceIsTheBestProposalOfItsAdvisor [

	| layout ring |
	ring := self levelOf: 8 edges: ((1 to: 8) collect: [ :each |
		         {
			         each.
			         (each \\ 8 + 1) } ]).
	layout := LmAutomaticLayout new.
	layout advisor: (LmLayoutAdvisor new
		 selectors: { LmStressLayoutSelector new };
		 yourself).
	self assert: (layout choiceFor: ring) equals: #stress.
	self assert: (layout layoutFor: ring) class equals: LmStressLayout
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testCyclicGraphGetsStress [

	| edges |
	edges := OrderedCollection new.
	1 to: 10 do: [ :each |
		#( 1 3 ) do: [ :step |
			| other |
			other := each + step - 1 \\ 10 + 1.
			edges
				add: {
					each.
					other };
				add: {
					other.
					each } ] ].
	self assert: (self choiceFor: 10 edges: edges) equals: #stress
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testDeepTreeGoesInATree [

	self
		assert: (self choiceFor: 10 edges: ((1 to: 9) collect: [ :each |
			  {
				  each.
				  (each + 1) } ]))
		equals: #tree
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testHubGoesInTheMiddleOfACircle [

	| edges |
	edges := ((2 to: 12) collect: [ :each |
		          {
			          1.
			          each } ]) , ((2 to: 11) collect: [ :each |
			          {
				          each.
				          (each + 1) } ]).
	self assert: (self choiceFor: 12 edges: edges) equals: #centeredCircle
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testMostlyAcyclicGraphGoesInLayers [

	| edges |
	edges := #( #( 1 2 ) #( 1 3 ) #( 2 4 ) #( 3 4 ) #( 4 5 ) #( 2 5 ) #( 5 6 ) #( 3 6 ) ).
	self assert: (self choiceFor: 6 edges: edges) equals: #layered
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testNodesWithoutEdgesGoInAGrid [

	self assert: (self choiceFor: 10 edges: #(  )) equals: #grid
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testPlacementIsTheOneOfTheChosenLayout [

	| level |
	level := self levelOf: 8 edges: ((1 to: 8) collect: [ :each |
		          {
			          each.
			          (each \\ 8 + 1) } ]).
	self
		assert: (level nodes collect: [ :each | (LmAutomaticLayout new place: level) positionOf: each ])
		equals: (level nodes collect: [ :each | (LmCircleLayout new place: level) positionOf: each ])
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testRingGoesOnACircle [

	self
		assert: (self choiceFor: 8 edges: ((1 to: 8) collect: [ :each |
			  {
				  each.
				  (each \\ 8 + 1) } ]))
		equals: #circle
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testThousandNodesGetForce [

	| edges |
	edges := (1 to: 999) collect: [ :each |
		         {
			         each.
			         (each \\ 7 + 1) } ].
	self assert: (self choiceFor: 1000 edges: edges) equals: #force
]

{ #category : 'tests' }
LmAutomaticLayoutTest >> testTwoNodesGoInAGrid [

	self assert: (self choiceFor: 2 edges: #( #( 1 2 ) )) equals: #grid
]
