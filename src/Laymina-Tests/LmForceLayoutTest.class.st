"
I check `LmForceLayout`: determinism through the seed, spring lengths, no overlap, component packing, and its stepper.
"
Class {
	#name : 'LmForceLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmForceLayoutTest >> centerDistanceIn: aResult from: aModel to: anotherModel [

	^ (aResult boundsOfModel: aModel) floatCenter distanceTo: (aResult boundsOfModel: anotherModel) floatCenter
]

{ #category : 'private' }
LmForceLayoutTest >> chainGraph: aCount [

	| graph |
	graph := LmGraph new.
	graph layout: LmForceLayout new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	1 to: aCount - 1 do: [ :each | graph addEdgeFromModel: each toModel: each + 1 ].
	^ graph
]

{ #category : 'tests - collision' }
LmForceLayoutTest >> crowdedStarWith: aLayout [
	"A hub with twelve large leaves on short springs: without collision the leaves overlap."

	| graph |
	graph := LmGraph new.
	graph nodes: (0 to: 12) extent: [ :each | 60 @ 60 ].
	1 to: 12 do: [ :each | graph addEdgeFromModel: 0 toModel: each ].
	graph layout: (aLayout
		 springLength: 1;
		 yourself).
	^ graph computeLayout
]

{ #category : 'private' }
LmForceLayoutTest >> largestMoveFrom: aPlacement in: aLevel alpha: aNumber [
	"Run a force layout starting from aPlacement on aLevel with aNumber as starting temperature; answer how far the node moving most went."

	| stepper |
	stepper := (LmForceLayout new
		            initialLayout: LmHorizontalLineLayout new;
		            alpha: aNumber;
		            yourself) stepperOn: aLevel.
	stepper run.
	^ aLevel nodes
		  inject: 0
		  into: [ :max :each | max max: ((stepper placement positionOf: each) distanceTo: (aPlacement positionOf: each)) ]
]

{ #category : 'tests - collision' }
LmForceLayoutTest >> overlapsIn: aResult [
	"Answer the number of pairs of nodes overlapping by more than a pixel."

	| boxes count |
	boxes := (0 to: 12) collect: [ :each | (aResult boundsOfModel: each) insetBy: 0.5 ].
	count := 0.
	1 to: boxes size do: [ :i |
	i + 1 to: boxes size do: [ :j | ((boxes at: i) intersects: (boxes at: j)) ifTrue: [ count := count + 1 ] ] ].
	^ count
]

{ #category : 'tests - collision' }
LmForceLayoutTest >> testCollisionIsOnByDefault [

	self assert: LmForceLayout new collisionStrength equals: 0.7.
	self assert: (self overlapsIn: (self crowdedStarWith: LmForceLayout new)) equals: 0.
	self assert: (self overlapsIn: (self crowdedStarWith: (LmForceLayout new collisionStrength: 0))) > 0
]

{ #category : 'tests - collision' }
LmForceLayoutTest >> testCollisionKeepsNodesFromOverlapping [

	self
		assert: (self overlapsIn: (self crowdedStarWith: (LmForceLayout new
			   collisionStrength: 1;
			   yourself)))
		equals: 0
]

{ #category : 'tests - collision' }
LmForceLayoutTest >> testCollisionPaddingKeepsAGap [

	| result boxes |
	result := self crowdedStarWith: (LmForceLayout new
		           collisionStrength: 1;
		           collisionPadding: 10;
		           yourself).
	boxes := (0 to: 12) collect: [ :each | (result boundsOfModel: each) expandBy: 4 ].
	1 to: boxes size do: [ :i | i + 1 to: boxes size do: [ :j | self deny: ((boxes at: i) intersects: (boxes at: j)) ] ]
]

{ #category : 'tests' }
LmForceLayoutTest >> testComponentsAreSimulatedApartAndPacked [

	| graph result |
	graph := self chainGraph: 3.
	graph addNode: #alone extent: 10 @ 10.
	result := graph computeLayout.
	self assert:
		(result boundsOfModel: #alone) left >= ((1 to: 3) inject: 0 into: [ :max :each | max max: (result boundsOfModel: each) right ])
]

{ #category : 'tests' }
LmForceLayoutTest >> testConnectedNodesEndNearTheSpringLength [

	| result |
	result := (self chainGraph: 10) computeLayout.
	1 to: 9 do: [ :each | self assert: ((self centerDistanceIn: result from: each to: each + 1) between: 30 and: 90) ]
]

{ #category : 'tests' }
LmForceLayoutTest >> testHubWithManyLeavesStaysBounded [

	| graph result hub |
	graph := LmGraph new.
	graph nodes: (1 to: 150) extent: [ :each | 20 @ 10 ].
	2 to: 150 do: [ :each | graph addEdgeFromModel: 1 toModel: each ].
	graph layout: LmForceLayout new.
	result := graph computeLayout.
	hub := (result boundsOfModel: 1) floatCenter.
	self assert: result extent x < 2000.
	self assert: result extent y < 2000.
	self assert: ((2 to: 150) allSatisfy: [ :each | ((result boundsOfModel: each) floatCenter distanceTo: hub) < 400 ])
]

{ #category : 'tests' }
LmForceLayoutTest >> testInitialLayoutGivesTheStartPositions [

	| graph level line stepper |
	graph := self chainGraph: 4.
	level := LmLevel childrenOf: graph.
	line := LmHorizontalLineLayout new place: level.
	stepper := (LmForceLayout new
		            initialLayout: LmHorizontalLineLayout new;
		            yourself) stepperOn: level.
	self
		assert: (level nodes collect: [ :each | stepper placement positionOf: each ])
		equals: (level nodes collect: [ :each | line positionOf: each ])
]

{ #category : 'tests' }
LmForceLayoutTest >> testLowAlphaKeepsNodesNearTheirStart [

	| graph level line |
	graph := self chainGraph: 6.
	level := LmLevel childrenOf: graph.
	line := LmHorizontalLineLayout new place: level.
	self assert: (self largestMoveFrom: line in: level alpha: 0.01) * 3 < (self largestMoveFrom: line in: level alpha: 1)
]

{ #category : 'tests' }
LmForceLayoutTest >> testNodesDoNotOverlap [

	| result |
	result := (self chainGraph: 20) computeLayout.
	1 to: 20 do: [ :each |
	each + 1 to: 20 do: [ :other | self deny: ((result boundsOfModel: each) intersects: (result boundsOfModel: other)) ] ]
]

{ #category : 'tests' }
LmForceLayoutTest >> testOtherSeedGivesAnotherLayout [

	| graph first |
	graph := self chainGraph: 10.
	first := graph computeLayout boundsOfModel: 5.
	graph layout initialLayout seed: 7.
	self deny: (graph computeLayout boundsOfModel: 5) equals: first
]

{ #category : 'tests' }
LmForceLayoutTest >> testRandomInitialLayoutWithAGeneratorChangesFromRunToRun [

	| graph first |
	graph := self chainGraph: 5.
	graph layout initialLayout random: (Random seed: 7).
	first := graph computeLayout boundsOfModel: 3.
	self deny: (graph computeLayout boundsOfModel: 3) equals: first
]

{ #category : 'tests' }
LmForceLayoutTest >> testSameSeedGivesTheSameLayout [

	| graph |
	graph := self chainGraph: 10.
	self assert: (graph computeLayout boundsOfModel: 5) equals: (graph computeLayout boundsOfModel: 5)
]

{ #category : 'tests' }
LmForceLayoutTest >> testStartsAtRandomByDefault [

	self assert: LmForceLayout new initialLayout class equals: LmRandomLayout
]

{ #category : 'tests' }
LmForceLayoutTest >> testStepperPlacementMovesWithTheSteps [

	| graph level stepper before |
	graph := self chainGraph: 3.
	level := LmLevel childrenOf: graph.
	stepper := LmForceLayout new stepperOn: level.
	before := stepper placement positionOf: graph nodes first.
	stepper step.
	self deny: (stepper placement positionOf: graph nodes first) equals: before
]

{ #category : 'tests' }
LmForceLayoutTest >> testStepperStopsAfterTheIterations [

	| graph level stepper |
	graph := self chainGraph: 3.
	level := LmLevel childrenOf: graph.
	stepper := (LmForceLayout new
		            iterations: 5;
		            yourself) stepperOn: level.
	7 timesRepeat: [ stepper step ].
	self assert: stepper stepCount equals: 5.
	self assert: stepper isDone
]
