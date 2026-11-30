"
I check that the proposals of an `LmLayoutAdvisor` are ranked by score and give their reasons, and that its best proposal is the choice of `LmAutomaticLayout` on the graphs of `LmAutomaticLayoutTest` and on the sample graphs of the layouts.
"
Class {
	#name : 'LmLayoutAdvisorTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmLayoutAdvisorTest >> assertBestFor: aLevel is: aSymbol [
	"The best proposal is aSymbol, as the choice of the automatic layout."

	self assert: (LmLayoutAdvisor new bestProposalFor: aLevel) name equals: aSymbol.
	self assert: (LmAutomaticLayout new choiceFor: aLevel) equals: aSymbol
]

{ #category : 'private' }
LmLayoutAdvisorTest >> levelOf: aCount edges: aCollection [
	"Answer the level of the numbers 1 to aCount, 10 @ 10 each, with an edge for each pair of aCollection."

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	aCollection do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmLayoutAdvisorTest >> ring [

	^ self levelOf: 8 edges: ((1 to: 8) collect: [ :each |
		   {
			   each.
			   (each \\ 8 + 1) } ])
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testASelectorProposesNothingWhenTheLayoutDoesNotFit [

	self assert: (LmCircleLayoutSelector new proposalsFor: (LmGraphProfile on: (self levelOf: 10 edges: #(  )))) isEmpty
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testBestProposalHoldsALayoutOfItsKind [

	self assert: (LmLayoutAdvisor new bestProposalFor: self ring) layout class equals: LmCircleLayout
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testBushyTreeGoesInBalloons [

	| edges |
	edges := #( #( 1 2 ) #( 1 3 ) ) , ((4 to: 12) collect: [ :each |
		          {
			          2.
			          each } ]) , ((13 to: 21) collect: [ :each |
			          {
				          3.
				          each } ]).
	self assertBestFor: (self levelOf: 21 edges: edges) is: #balloonTree
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testCyclicGraphGetsStress [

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
	self assertBestFor: (self levelOf: 10 edges: edges) is: #stress
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testDeepTreeGoesInATree [

	self
		assertBestFor: (self levelOf: 10 edges: ((1 to: 9) collect: [ :each |
			  {
				  each.
				  (each + 1) } ]))
		is: #tree
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testHubGoesInTheMiddleOfACircle [

	self
		assertBestFor: (self levelOf: 12 edges: ((2 to: 12) collect: [ :each |
			  {
				  1.
				  each } ]) , ((2 to: 11) collect: [ :each |
					  {
						  each.
						  (each + 1) } ]))
		is: #centeredCircle
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testMostlyAcyclicGraphGoesInLayers [

	self
		assertBestFor: (self levelOf: 6 edges: #( #( 1 2 ) #( 1 3 ) #( 2 4 ) #( 3 4 ) #( 4 5 ) #( 2 5 ) #( 5 6 ) #( 3 6 ) ))
		is: #layered
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testNodesWithoutEdgesGoInAGrid [

	self assertBestFor: (self levelOf: 10 edges: #(  )) is: #grid
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testProposalsAreRankedByScore [

	| scores |
	scores := (LmLayoutAdvisor new proposalsFor: self ring) collect: [ :each | each score ].
	self assert: scores size > 1.
	self assert: scores equals: (scores sorted: [ :a :b | a >= b ])
]

{ #category : 'tests' }
LmLayoutAdvisorTest >> testProposalsGiveTheirReasons [

	(LmLayoutAdvisor new proposalsFor: self ring) do: [ :each |
		self assert: (each score between: 0 and: 1).
		self deny: each reasons isEmpty ]
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testRingGoesOnACircle [

	self assertBestFor: self ring is: #circle
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testSampleGraphsKeepTheirChoices [
	"The choices of the first-match rules of LmAutomaticLayout on the sample graphs, recorded before it asked the advisor."

	{
		(LmLayout sampleSmall -> #tree).
		(LmLayout sampleMedium -> #tree).
		(LmSugiyamaLayout sampleSmall -> #layered).
		(LmSugiyamaLayout sampleMedium -> #layered).
		(LmTreeMapLayout sampleSmall -> #grid).
		(LmComponentsLayout sampleSmall -> #tree).
		(LmComponentsLayout sampleMedium -> #balloonTree) } do: [ :each |
		self assertBestFor: (LmLevel childrenOf: each key) is: each value ].
	self assertBestFor: LmLevel instanceCollectionHierarchy is: #tree
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testThousandNodesGetForce [

	self
		assertBestFor: (self levelOf: 1000 edges: ((1 to: 999) collect: [ :each |
			  {
				  each.
				  (each \\ 7 + 1) } ]))
		is: #force
]

{ #category : 'tests - choices' }
LmLayoutAdvisorTest >> testTwoNodesGoInAGrid [

	self assertBestFor: (self levelOf: 2 edges: #( #( 1 2 ) )) is: #grid
]
